<?php

namespace App\Controller\Api;

use App\Api\Champs;
use App\Api\Presenter;
use App\Entity\Enum\StatutUtilisateur;
use App\Entity\Enum\TypeOuverture;
use App\Entity\Salle;
use App\Entity\Suivi;
use App\Entity\Utilisateur;
use App\Repository\GrimpeRepository;
use App\Repository\OuvertureRepository;
use App\Repository\SalleRepository;
use App\Repository\SuiviRepository;
use App\Repository\UtilisateurRepository;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\PasswordHasher\Hasher\UserPasswordHasherInterface;
use Symfony\Component\Routing\Attribute\Route;
use Symfony\Component\Security\Http\Attribute\CurrentUser;

/**
 * Profil de l'utilisateur connecté et données qui lui sont propres.
 * Aucune route ne prend d'identifiant d'utilisateur : impossible de lire les données d'un autre (IDOR).
 */
#[Route('/api')]
class MeController extends AbstractController
{
    public function __construct(private Presenter $presenter, private EntityManagerInterface $em)
    {
    }

    #[Route('/me', name: 'api_me', methods: ['GET'])]
    public function me(#[CurrentUser] Utilisateur $utilisateur): JsonResponse
    {
        return $this->json($this->presenter->utilisateur($utilisateur));
    }

    #[Route('/me', name: 'api_me_modifier', methods: ['PATCH'])]
    public function modifier(
        #[CurrentUser] Utilisateur $utilisateur,
        Request $request,
        UtilisateurRepository $utilisateurs,
        UserPasswordHasherInterface $hasher,
    ): JsonResponse {
        $champs = Champs::depuis($request);

        if ($champs->a('nom')) {
            $utilisateur->setNom($champs->texte('nom', max: 100));
        }
        if ($champs->a('prenom')) {
            $utilisateur->setPrenom($champs->texte('prenom', max: 100));
        }
        if ($champs->a('genre')) {
            $utilisateur->setGenre(AuthController::genre($champs));
        }
        if ($champs->a('langue')) {
            $utilisateur->setLangue(AuthController::langue($champs) ?? 'fr');
        }

        $pseudo = $champs->a('nom_utilisateur')
            ? $champs->texte('nom_utilisateur', requis: true, min: 3, max: 50, motif: AuthController::MOTIF_PSEUDO)
            : null;
        $email = $champs->a('email') ? $champs->email('email', requis: true) : null;

        // Changement de mot de passe : l'ancien est exigé
        if ($champs->a('nouveau_mot_de_passe')) {
            $nouveau = $champs->texte('nouveau_mot_de_passe', requis: true, min: 8, max: 4096);
            $actuel = $champs->texte('mot_de_passe_actuel', requis: true, max: 4096);
            if ($actuel !== null && !$hasher->isPasswordValid($utilisateur, $actuel)) {
                $champs->erreur('mot_de_passe_actuel', 'Mot de passe incorrect.');
            }
            if ($nouveau !== null && !$champs->aDesErreurs()) {
                $utilisateur->setPassword($hasher->hashPassword($utilisateur, $nouveau));
            }
        }

        $champs->valider();

        if ($pseudo !== null && $pseudo !== $utilisateur->getNomUtilisateur()) {
            if ($utilisateurs->findOneBy(['nomUtilisateur' => $pseudo]) !== null) {
                throw new ConflictHttpException("Ce nom d'utilisateur est déjà pris.");
            }
            $utilisateur->setNomUtilisateur($pseudo);
        }
        if ($email !== null && $email !== $utilisateur->getEmail()) {
            if ($utilisateurs->findOneBy(['email' => $email]) !== null) {
                throw new ConflictHttpException('Un compte existe déjà avec cette adresse email.');
            }
            $utilisateur->setEmail($email);
        }

        $this->em->flush();

        return $this->json($this->presenter->utilisateur($utilisateur));
    }

    /**
     * Désinscription : le compte n'est pas supprimé mais désactivé (puis anonymisé plus tard).
     * Les partages de séances avec les salles sont retirés.
     */
    #[Route('/me', name: 'api_me_supprimer', methods: ['DELETE'])]
    public function supprimer(#[CurrentUser] Utilisateur $utilisateur, SuiviRepository $suivis): Response
    {
        foreach ($suivis->findBy(['utilisateur' => $utilisateur]) as $suivi) {
            $this->em->remove($suivi);
        }
        $utilisateur->setStatut(StatutUtilisateur::Desinscrit);
        $this->em->flush();

        return new Response(status: 204);
    }

    #[Route('/salles/{id}/favorite', name: 'api_favorite_definir', requirements: ['id' => '\d+'], methods: ['PUT'])]
    public function definirFavorite(#[CurrentUser] Utilisateur $utilisateur, Salle $salle): Response
    {
        $utilisateur->setSalleFavorite($salle);
        $this->em->flush();

        return new Response(status: 204);
    }

    #[Route('/salles/{id}/favorite', name: 'api_favorite_retirer', requirements: ['id' => '\d+'], methods: ['DELETE'])]
    public function retirerFavorite(#[CurrentUser] Utilisateur $utilisateur, Salle $salle): Response
    {
        if ($utilisateur->getSalleFavorite() === $salle) {
            $utilisateur->setSalleFavorite(null);
            $this->em->flush();
        }

        return new Response(status: 204);
    }

    #[Route('/me/suivis', name: 'api_suivis', methods: ['GET'])]
    public function suivis(#[CurrentUser] Utilisateur $utilisateur, SuiviRepository $suivis): JsonResponse
    {
        return $this->json(array_map(fn (Suivi $s) => [
            'id_salle' => $s->getSalle()?->getId(),
            'cree_le' => $s->getCreeLe()?->format(\DATE_ATOM),
        ], $suivis->findBy(['utilisateur' => $utilisateur], ['creeLe' => 'ASC'])));
    }

    /**
     * Partager ses séances avec une salle (idempotent).
     */
    #[Route('/salles/{id}/suivi', name: 'api_suivi_ajouter', requirements: ['id' => '\d+'], methods: ['PUT'])]
    public function ajouterSuivi(#[CurrentUser] Utilisateur $utilisateur, Salle $salle, SuiviRepository $suivis): Response
    {
        if ($suivis->findOneBy(['utilisateur' => $utilisateur, 'salle' => $salle]) === null) {
            $this->em->persist((new Suivi())->setUtilisateur($utilisateur)->setSalle($salle));
            $this->em->flush();
        }

        return new Response(status: 204);
    }

    #[Route('/salles/{id}/suivi', name: 'api_suivi_retirer', requirements: ['id' => '\d+'], methods: ['DELETE'])]
    public function retirerSuivi(#[CurrentUser] Utilisateur $utilisateur, Salle $salle, SuiviRepository $suivis): Response
    {
        $suivi = $suivis->findOneBy(['utilisateur' => $utilisateur, 'salle' => $salle]);
        if ($suivi !== null) {
            $this->em->remove($suivi);
            $this->em->flush();
        }

        return new Response(status: 204);
    }

    /**
     * Part des lignes actives réussies, par salle et par type (calculée côté serveur).
     */
    #[Route('/me/progressions', name: 'api_progressions', methods: ['GET'])]
    public function progressions(
        #[CurrentUser] Utilisateur $utilisateur,
        OuvertureRepository $ouvertures,
        GrimpeRepository $grimpes,
        SalleRepository $salles,
    ): JsonResponse {
        $totaux = $ouvertures->totauxActifsParSalle();
        $reussies = $grimpes->lignesReussiesParSalle($utilisateur);

        $resultat = [];
        foreach ($salles->findBy([], ['id' => 'ASC']) as $salle) {
            $id = $salle->getId();
            if (!isset($totaux[$id])) {
                continue;
            }
            $progression = ['salle_id' => $id];
            foreach (TypeOuverture::cases() as $type) {
                $progression[$type->value] = [
                    'reussies' => $reussies[$id][$type->value] ?? 0,
                    'total' => $totaux[$id][$type->value] ?? 0,
                ];
            }
            $resultat[] = $progression;
        }

        return $this->json($resultat);
    }

    /**
     * Carnet : les lignes grimpées par l'utilisateur et ses statistiques cumulées sur chacune.
     * Filtres : ?salle=ID&type=voie|bloc
     */
    #[Route('/me/lignes', name: 'api_carnet', methods: ['GET'])]
    public function carnet(#[CurrentUser] Utilisateur $utilisateur, Request $request, GrimpeRepository $grimpes): JsonResponse
    {
        $salle = $request->query->has('salle') ? $request->query->getInt('salle') : null;
        $type = TypeOuverture::tryFrom($request->query->getString('type'));

        return $this->json(array_map(fn (array $ligne) => [
            'ligne' => $this->presenter->ligne($ligne['ligne']),
            'nb_seances' => $ligne['nb_seances'],
            'montees' => $ligne['montees'],
            'tops' => $ligne['tops'],
            'flash' => $ligne['flash'],
            'montees_tete' => $ligne['montees_tete'],
            'tops_tete' => $ligne['tops_tete'],
            'flash_tete' => $ligne['flash_tete'],
            'reussie' => $ligne['tops'] > 0 || $ligne['tops_tete'] > 0,
            'premiere_date' => $ligne['premiere_date']->format('Y-m-d'),
            'derniere_date' => $ligne['derniere_date']->format('Y-m-d'),
        ], $grimpes->carnet($utilisateur, $salle, $type)));
    }
}
