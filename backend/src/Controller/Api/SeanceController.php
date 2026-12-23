<?php

namespace App\Controller\Api;

use App\Api\Champs;
use App\Api\Exception\ValidationException;
use App\Api\Presenter;
use App\Api\SeanceEditeur;
use App\Entity\Grimpe;
use App\Entity\Seance;
use App\Entity\Utilisateur;
use App\Repository\GrimpeRepository;
use App\Repository\SeanceRepository;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Symfony\Component\Routing\Attribute\Route;
use Symfony\Component\Security\Http\Attribute\CurrentUser;

/**
 * Séances et grimpes de l'utilisateur connecté.
 * Une séance ou une grimpe d'un autre utilisateur renvoie 404 (protection IDOR).
 */
#[Route('/api')]
class SeanceController extends AbstractController
{
    public function __construct(
        private Presenter $presenter,
        private EntityManagerInterface $em,
        private SeanceEditeur $editeur,
        private SeanceRepository $seances,
        private GrimpeRepository $grimpes,
    ) {
    }

    /**
     * Filtres : ?salle=ID&from=AAAA-MM-JJ&to=AAAA-MM-JJ. Ajouter ?grimpes=0 pour ne pas inclure les grimpes.
     */
    #[Route('/seances', name: 'api_seances_liste', methods: ['GET'])]
    public function liste(#[CurrentUser] Utilisateur $utilisateur, Request $request): JsonResponse
    {
        $filtres = new Champs($request->query->all());
        $debut = $filtres->date('from');
        $fin = $filtres->date('to');
        $filtres->valider();

        $qb = $this->seances->createQueryBuilder('s')
            ->addSelect('g')
            ->leftJoin('s.grimpes', 'g')
            ->where('s.utilisateur = :utilisateur')
            ->setParameter('utilisateur', $utilisateur)
            ->orderBy('s.dateSeance', 'DESC')
            ->addOrderBy('s.id', 'DESC');
        if ($request->query->has('salle')) {
            $qb->andWhere('IDENTITY(s.salle) = :salle')->setParameter('salle', $request->query->getInt('salle'));
        }
        if ($debut !== null) {
            $qb->andWhere('s.dateSeance >= :debut')->setParameter('debut', $debut);
        }
        if ($fin !== null) {
            $qb->andWhere('s.dateSeance <= :fin')->setParameter('fin', $fin);
        }

        $avecGrimpes = $request->query->get('grimpes') !== '0';

        return $this->json(array_map(
            fn (Seance $s) => $this->presenter->seance($s, $avecGrimpes),
            $qb->getQuery()->getResult(),
        ));
    }

    #[Route('/seances/{id}', name: 'api_seances_detail', requirements: ['id' => '\d+'], methods: ['GET'])]
    public function detail(#[CurrentUser] Utilisateur $utilisateur, int $id): JsonResponse
    {
        return $this->json($this->presenter->seance($this->seance($utilisateur, $id)));
    }

    /**
     * Corps : {"salle_id": 1, "date": "2026-12-20", "grimpes": [{"ligne_id": 12, "montee": 2, "top": 1}, ...]}
     * salle_id peut être omis si des grimpes sont fournies ; date vaut aujourd'hui par défaut.
     */
    #[Route('/seances', name: 'api_seances_creer', methods: ['POST'])]
    public function creer(#[CurrentUser] Utilisateur $utilisateur, Request $request): JsonResponse
    {
        $seance = new Seance();
        $this->editeur->remplir($seance, $utilisateur, Champs::depuis($request));

        $this->em->persist($seance);
        $this->em->flush();

        return $this->json($this->presenter->seance($seance), 201);
    }

    /**
     * Modifie la salle ou la date ; si "grimpes" est fourni, remplace toutes les grimpes.
     */
    #[Route('/seances/{id}', name: 'api_seances_modifier', requirements: ['id' => '\d+'], methods: ['PUT', 'PATCH'])]
    public function modifier(#[CurrentUser] Utilisateur $utilisateur, int $id, Request $request): JsonResponse
    {
        $seance = $this->seance($utilisateur, $id);
        $this->editeur->remplir($seance, $utilisateur, Champs::depuis($request));
        $this->em->flush();

        return $this->json($this->presenter->seance($seance));
    }

    #[Route('/seances/{id}', name: 'api_seances_supprimer', requirements: ['id' => '\d+'], methods: ['DELETE'])]
    public function supprimer(#[CurrentUser] Utilisateur $utilisateur, int $id): Response
    {
        $this->em->remove($this->seance($utilisateur, $id));
        $this->em->flush();

        return new Response(status: 204);
    }

    /**
     * Filtres : ?seance=ID&ligne=ID
     */
    #[Route('/grimpes', name: 'api_grimpes_liste', methods: ['GET'])]
    public function grimpes(#[CurrentUser] Utilisateur $utilisateur, Request $request): JsonResponse
    {
        $qb = $this->grimpes->createQueryBuilder('g')
            ->join('g.seance', 's')
            ->where('s.utilisateur = :utilisateur')
            ->setParameter('utilisateur', $utilisateur)
            ->orderBy('s.dateSeance', 'DESC')
            ->addOrderBy('g.id');
        if ($request->query->has('seance')) {
            $qb->andWhere('s.id = :seance')->setParameter('seance', $request->query->getInt('seance'));
        }
        if ($request->query->has('ligne')) {
            $qb->andWhere('IDENTITY(g.ouverture) = :ligne')->setParameter('ligne', $request->query->getInt('ligne'));
        }

        return $this->json(array_map(fn (Grimpe $g) => $this->presenter->grimpe($g), $qb->getQuery()->getResult()));
    }

    #[Route('/grimpes/{id}', name: 'api_grimpes_detail', requirements: ['id' => '\d+'], methods: ['GET'])]
    public function grimpe(#[CurrentUser] Utilisateur $utilisateur, int $id): JsonResponse
    {
        return $this->json($this->presenter->grimpe($this->grimpeDe($utilisateur, $id)));
    }

    /**
     * Corps : {"ligne_id": 12, "montee": 2, "top": 1, "flash": false, "montee_tete": 0, "top_tete": 0, "flash_tete": false}
     */
    #[Route('/seances/{id}/grimpes', name: 'api_grimpes_creer', requirements: ['id' => '\d+'], methods: ['POST'])]
    public function ajouterGrimpe(#[CurrentUser] Utilisateur $utilisateur, int $id, Request $request): JsonResponse
    {
        $seance = $this->seance($utilisateur, $id);
        $champs = Champs::depuis($request);

        $ligneId = $champs->entier('ligne_id');
        foreach ($seance->getGrimpes() as $existante) {
            if ($existante->getOuverture()?->getId() === $ligneId) {
                throw new ConflictHttpException(sprintf('Cette ligne est déjà dans la séance (grimpe %d) : modifiez-la.', $existante->getId()));
            }
        }

        $grimpe = new Grimpe();
        $seance->addGrimpe($grimpe);
        $this->valider($this->editeur->appliquer($grimpe, $champs));

        $this->em->flush();

        return $this->json($this->presenter->grimpe($grimpe), 201);
    }

    /**
     * Modification partielle : seuls les champs fournis changent.
     */
    #[Route('/grimpes/{id}', name: 'api_grimpes_modifier', requirements: ['id' => '\d+'], methods: ['PUT', 'PATCH'])]
    public function modifierGrimpe(#[CurrentUser] Utilisateur $utilisateur, int $id, Request $request): JsonResponse
    {
        $grimpe = $this->grimpeDe($utilisateur, $id);
        $champs = Champs::depuis($request);

        $ligneId = $champs->entier('ligne_id');
        foreach ($grimpe->getSeance()->getGrimpes() as $autre) {
            if ($autre !== $grimpe && $ligneId !== null && $autre->getOuverture()?->getId() === $ligneId) {
                throw new ConflictHttpException('Cette ligne est déjà dans la séance.');
            }
        }

        $this->valider($this->editeur->appliquer($grimpe, $champs));
        $this->em->flush();

        return $this->json($this->presenter->grimpe($grimpe));
    }

    #[Route('/grimpes/{id}', name: 'api_grimpes_supprimer', requirements: ['id' => '\d+'], methods: ['DELETE'])]
    public function supprimerGrimpe(#[CurrentUser] Utilisateur $utilisateur, int $id): Response
    {
        $grimpe = $this->grimpeDe($utilisateur, $id);
        $grimpe->getSeance()->removeGrimpe($grimpe);
        $this->em->flush();

        return new Response(status: 204);
    }

    private function seance(Utilisateur $utilisateur, int $id): Seance
    {
        return $this->seances->findOneBy(['id' => $id, 'utilisateur' => $utilisateur])
            ?? throw new NotFoundHttpException('Séance introuvable.');
    }

    private function grimpeDe(Utilisateur $utilisateur, int $id): Grimpe
    {
        $grimpe = $this->grimpes->find($id);
        if ($grimpe === null || $grimpe->getSeance()?->getUtilisateur() !== $utilisateur) {
            throw new NotFoundHttpException('Grimpe introuvable.');
        }

        return $grimpe;
    }

    /**
     * @param array<string, string> $erreurs
     */
    private function valider(array $erreurs): void
    {
        if ($erreurs !== []) {
            throw new ValidationException($erreurs);
        }
    }
}
