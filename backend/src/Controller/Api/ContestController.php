<?php

namespace App\Controller\Api;

use App\Api\Champs;
use App\Api\Exception\ValidationException;
use App\Api\Presenter;
use App\Entity\Contest;
use App\Entity\ContestInscription;
use App\Entity\ContestResultat;
use App\Entity\Enum\StatutContest;
use App\Entity\Enum\StatutInscription;
use App\Entity\Enum\StatutOuverture;
use App\Entity\Ouverture;
use App\Entity\Salle;
use App\Entity\Utilisateur;
use App\Repository\ContestInscriptionRepository;
use App\Repository\ContestRepository;
use App\Repository\ContestResultatRepository;
use App\Repository\OuvertureRepository;
use App\Repository\SalleRepository;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpKernel\Exception\AccessDeniedHttpException;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Symfony\Component\Routing\Attribute\Route;
use Symfony\Component\Security\Http\Attribute\CurrentUser;

/**
 * Contests : consultation (publique), participations et tops (utilisateur connecté).
 * La création des contests se fait dans le back-office.
 */
#[Route('/api/contests')]
class ContestController extends AbstractController
{
    public function __construct(
        private Presenter $presenter,
        private EntityManagerInterface $em,
        private ContestRepository $contests,
    ) {
    }

    /**
     * Filtres : ?salle=ID&type=voie|bloc&statut=permanent|a_venir|en_cours|termine
     */
    #[Route('', name: 'api_contests_liste', methods: ['GET'])]
    public function liste(Request $request, SalleRepository $salles): JsonResponse
    {
        $filtres = new Champs($request->query->all());
        $statut = $filtres->choix('statut', StatutContest::class);
        $type = $filtres->choix('type', \App\Entity\Enum\TypeOuverture::class);
        $filtres->valider();

        $salle = $request->query->has('salle') ? $salles->find($request->query->getInt('salle')) : null;

        $resultat = array_filter(
            $this->contests->findBy(['visible' => true], ['dateDebut' => 'DESC', 'id' => 'ASC']),
            fn (Contest $c) => ($statut === null || $c->getStatut() === $statut)
                && ($type === null || $c->getDiscipline() === $type)
                && ($salle === null || $c->isProposeDans($salle)),
        );

        return $this->json(array_values(array_map(fn (Contest $c) => $this->presenter->contest($c), $resultat)));
    }

    #[Route('/{id}', name: 'api_contests_detail', requirements: ['id' => '\d+'], methods: ['GET'])]
    public function detail(int $id): JsonResponse
    {
        return $this->json($this->presenter->contest($this->contest($id)));
    }

    /**
     * Lignes qui comptent pour le contest : la liste choisie, ou à défaut les lignes actives
     * de la discipline dans la plage de cotations. Filtre : ?salle=ID
     */
    #[Route('/{id}/lignes', name: 'api_contests_lignes', requirements: ['id' => '\d+'], methods: ['GET'])]
    public function lignes(int $id, Request $request, OuvertureRepository $ouvertures): JsonResponse
    {
        $contest = $this->contest($id);
        $salleId = $request->query->has('salle') ? $request->query->getInt('salle') : null;

        $candidates = $contest->getOuvertures()->isEmpty()
            ? $ouvertures->rechercher($salleId, $contest->getDiscipline(), StatutOuverture::Actif)
            : $contest->getOuvertures()->toArray();

        $lignes = array_filter(
            $candidates,
            fn (Ouverture $o) => $contest->concerne($o) && ($salleId === null || $o->getSalle()?->getId() === $salleId),
        );

        return $this->json(array_values(array_map(fn (Ouverture $o) => $this->presenter->ligne($o), $lignes)));
    }

    /**
     * Filtre : ?salle=ID
     */
    #[Route('/{id}/participations', name: 'api_contests_participations', requirements: ['id' => '\d+'], methods: ['GET'])]
    public function participations(int $id, Request $request, ContestInscriptionRepository $inscriptions): JsonResponse
    {
        $criteres = ['contest' => $this->contest($id)];
        if ($request->query->has('salle')) {
            $criteres['salle'] = $request->query->getInt('salle');
        }

        return $this->json(array_map(
            fn (ContestInscription $i) => $this->presenter->participation($i),
            $inscriptions->findBy($criteres, ['creeLe' => 'ASC']),
        ));
    }

    /**
     * Inscription de l'utilisateur connecté. Corps : {"salle_id": 1}
     * Contest payant : l'inscription est "en_attente" jusqu'à validation par le staff.
     */
    #[Route('/{id}/participations', name: 'api_contests_participer', requirements: ['id' => '\d+'], methods: ['POST'])]
    public function participer(
        #[CurrentUser] Utilisateur $utilisateur,
        int $id,
        Request $request,
        SalleRepository $salles,
        ContestInscriptionRepository $inscriptions,
    ): JsonResponse {
        $contest = $this->contest($id);
        $champs = Champs::depuis($request);
        $salleId = $champs->entier('salle_id', requis: true);
        $champs->valider();

        $salle = $salles->find($salleId);
        if ($salle === null || !$contest->isProposeDans($salle)) {
            throw ValidationException::champ('salle_id', "Ce contest n'est pas proposé dans cette salle.");
        }
        if ($contest->getStatut() === StatutContest::Termine) {
            throw new ConflictHttpException('Ce contest est terminé.');
        }
        if ($inscriptions->findOneBy(['contest' => $contest, 'utilisateur' => $utilisateur, 'salle' => $salle]) !== null) {
            throw new ConflictHttpException('Vous êtes déjà inscrit à ce contest dans cette salle.');
        }
        $this->verifierPlacesDisponibles($contest);

        $inscription = (new ContestInscription())
            ->setUtilisateur($utilisateur)
            ->setSalle($salle)
            ->setStatut($contest->isPayant() ? StatutInscription::EnAttente : StatutInscription::Valide);
        $contest->addInscription($inscription);
        $this->em->flush();

        return $this->json($this->presenter->participation($inscription), 201);
    }

    #[Route('/{id}/participations/{salleId}', name: 'api_contests_desinscrire', requirements: ['id' => '\d+', 'salleId' => '\d+'], methods: ['DELETE'])]
    public function desinscrire(
        #[CurrentUser] Utilisateur $utilisateur,
        int $id,
        int $salleId,
        ContestInscriptionRepository $inscriptions,
    ): Response {
        $inscription = $inscriptions->findOneBy(['contest' => $this->contest($id), 'utilisateur' => $utilisateur, 'salle' => $salleId])
            ?? throw new NotFoundHttpException('Inscription introuvable.');

        $inscription->getContest()->removeInscription($inscription);
        $this->em->flush();

        return new Response(status: 204);
    }

    /**
     * Filtres : ?salle=ID&user=ID
     */
    #[Route('/{id}/tops', name: 'api_contests_tops', requirements: ['id' => '\d+'], methods: ['GET'])]
    public function tops(int $id, Request $request, ContestResultatRepository $resultats): JsonResponse
    {
        $qb = $resultats->createQueryBuilder('r')
            ->addSelect('o', 'u')
            ->join('r.ouverture', 'o')
            ->join('r.utilisateur', 'u')
            ->where('r.contest = :contest')
            ->setParameter('contest', $this->contest($id))
            ->orderBy('r.creeLe', 'ASC');
        if ($request->query->has('salle')) {
            $qb->andWhere('IDENTITY(o.salle) = :salle')->setParameter('salle', $request->query->getInt('salle'));
        }
        if ($request->query->has('user')) {
            $qb->andWhere('u.id = :user')->setParameter('user', $request->query->getInt('user'));
        }

        return $this->json(array_map(fn (ContestResultat $r) => $this->presenter->top($r), $qb->getQuery()->getResult()));
    }

    /**
     * Valider une ligne du contest. Corps : {"ligne_id": 12, "top": true, "zone": false, "degaines": null}
     */
    #[Route('/{id}/tops', name: 'api_contests_ajouter_top', requirements: ['id' => '\d+'], methods: ['POST'])]
    public function ajouterTop(
        #[CurrentUser] Utilisateur $utilisateur,
        int $id,
        Request $request,
        OuvertureRepository $ouvertures,
        ContestInscriptionRepository $inscriptions,
        ContestResultatRepository $resultats,
    ): JsonResponse {
        $contest = $this->contest($id);
        $champs = Champs::depuis($request);
        $ligneId = $champs->entier('ligne_id', requis: true);
        $top = $champs->booleen('top', true);
        $zone = $champs->booleen('zone');
        $degaines = $champs->entier('degaines', min: 0, max: 200);
        $champs->valider();

        if (!in_array($contest->getStatut(), [StatutContest::EnCours, StatutContest::Permanent], true)) {
            throw new ConflictHttpException("Ce contest n'est pas en cours.");
        }

        $ligne = $ouvertures->find($ligneId);
        if ($ligne === null || !$contest->concerne($ligne) || $ligne->getStatut() !== StatutOuverture::Actif) {
            throw ValidationException::champ('ligne_id', 'Cette ligne ne fait pas partie du contest.');
        }
        if (!$top && !($zone && $contest->isAvecZone())) {
            throw ValidationException::champ('top', 'Indiquer un top, ou une zone si le contest les compte.');
        }

        $inscription = $inscriptions->findOneBy(['contest' => $contest, 'utilisateur' => $utilisateur, 'salle' => $ligne->getSalle()]);
        if ($inscription?->getStatut() !== StatutInscription::Valide) {
            throw new AccessDeniedHttpException('Il faut une inscription validée à ce contest dans la salle de cette ligne.');
        }
        if ($resultats->findOneBy(['contest' => $contest, 'utilisateur' => $utilisateur, 'ouverture' => $ligne]) !== null) {
            throw new ConflictHttpException('Cette ligne est déjà validée pour ce contest.');
        }

        $resultat = (new ContestResultat())
            ->setContest($contest)
            ->setUtilisateur($utilisateur)
            ->setOuverture($ligne)
            ->setTop($top)
            ->setZone($contest->isAvecZone() && ($zone || $top))
            ->setDegaines($contest->isAvecDegaines() ? $degaines : null);
        $this->em->persist($resultat);
        $this->em->flush();

        return $this->json($this->presenter->top($resultat), 201);
    }

    #[Route('/{id}/tops/{ligneId}', name: 'api_contests_retirer_top', requirements: ['id' => '\d+', 'ligneId' => '\d+'], methods: ['DELETE'])]
    public function retirerTop(
        #[CurrentUser] Utilisateur $utilisateur,
        int $id,
        int $ligneId,
        ContestResultatRepository $resultats,
    ): Response {
        $resultat = $resultats->findOneBy(['contest' => $this->contest($id), 'utilisateur' => $utilisateur, 'ouverture' => $ligneId])
            ?? throw new NotFoundHttpException('Top introuvable.');

        $this->em->remove($resultat);
        $this->em->flush();

        return new Response(status: 204);
    }

    private function contest(int $id): Contest
    {
        $contest = $this->contests->find($id);
        if ($contest === null || !$contest->isVisible()) {
            throw new NotFoundHttpException('Contest introuvable.');
        }

        return $contest;
    }

    private function verifierPlacesDisponibles(Contest $contest): void
    {
        if ($contest->getMaxParticipants() === null) {
            return;
        }

        $places = $contest->getInscriptions()->filter(
            fn (ContestInscription $i) => $i->getStatut() !== StatutInscription::Refuse,
        )->count();

        if ($places >= $contest->getMaxParticipants()) {
            throw new ConflictHttpException('Ce contest est complet.');
        }
    }
}
