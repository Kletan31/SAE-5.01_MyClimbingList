<?php

namespace App\Controller\Api;

use App\Api\Champs;
use App\Api\Presenter;
use App\Entity\Classement;
use App\Entity\Enum\TypeOuverture;
use App\Repository\ClassementRepository;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\Routing\Attribute\Route;

class ClassementController extends AbstractController
{
    /**
     * Classement Alti Ligue le plus récent (ou à une date donnée).
     * Paramètres : ?type=voie|bloc (obligatoire) &date=AAAA-MM-JJ &salle=ID (le rang reste le rang général).
     */
    #[Route('/api/classements', name: 'api_classements', methods: ['GET'])]
    public function classement(Request $request, ClassementRepository $classements, Presenter $presenter): JsonResponse
    {
        $filtres = new Champs($request->query->all());
        $type = $filtres->choix('type', TypeOuverture::class, requis: true);
        $date = $filtres->date('date') ?? new \DateTimeImmutable('today');
        $filtres->valider();

        $dateClassement = $classements->createQueryBuilder('c')
            ->select('MAX(c.date)')
            ->where('c.type = :type AND c.date <= :date')
            ->setParameter('type', $type)
            ->setParameter('date', $date)
            ->getQuery()
            ->getSingleScalarResult();
        if ($dateClassement === null) {
            return $this->json([]);
        }

        $qb = $classements->createQueryBuilder('c')
            ->addSelect('u')
            ->join('c.utilisateur', 'u')
            ->where('c.type = :type AND c.date = :date')
            ->setParameter('type', $type)
            ->setParameter('date', new \DateTimeImmutable($dateClassement))
            ->orderBy('c.rang', 'ASC');
        if ($request->query->has('salle')) {
            $qb->andWhere('IDENTITY(c.salle) = :salle')->setParameter('salle', $request->query->getInt('salle'));
        }

        return $this->json(array_map(fn (Classement $c) => $presenter->classement($c), $qb->getQuery()->getResult()));
    }
}
