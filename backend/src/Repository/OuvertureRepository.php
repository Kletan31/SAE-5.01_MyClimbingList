<?php

namespace App\Repository;

use App\Entity\Enum\StatutOuverture;
use App\Entity\Enum\TypeOuverture;
use App\Entity\Ouverture;
use Doctrine\Bundle\DoctrineBundle\Repository\ServiceEntityRepository;
use Doctrine\Persistence\ManagerRegistry;

/**
 * @extends ServiceEntityRepository<Ouverture>
 */
class OuvertureRepository extends ServiceEntityRepository
{
    public function __construct(ManagerRegistry $registry)
    {
        parent::__construct($registry, Ouverture::class);
    }

    /**
     * Topo : lignes filtrées, avec leur salle et leur propriété (une seule requête).
     *
     * @return list<Ouverture>
     */
    public function rechercher(?int $salleId = null, ?TypeOuverture $type = null, ?StatutOuverture $statut = StatutOuverture::Actif): array
    {
        $qb = $this->createQueryBuilder('o')
            ->addSelect('s', 'p')
            ->join('o.salle', 's')
            ->leftJoin('o.propriete', 'p')
            ->orderBy('s.id')
            ->addOrderBy('o.type')
            ->addOrderBy('o.relais')
            ->addOrderBy('o.id');

        if ($salleId !== null) {
            $qb->andWhere('s.id = :salle')->setParameter('salle', $salleId);
        }
        if ($type !== null) {
            $qb->andWhere('o.type = :type')->setParameter('type', $type);
        }
        if ($statut !== null) {
            $qb->andWhere('o.statut = :statut')->setParameter('statut', $statut);
        }

        return $qb->getQuery()->getResult();
    }

    /**
     * Nombre de lignes actives par salle et par type.
     *
     * @return array<int, array<string, int>> [salle_id => [type => nombre]]
     */
    public function totauxActifsParSalle(): array
    {
        $lignes = $this->createQueryBuilder('o')
            ->select('IDENTITY(o.salle) AS salle, o.type AS type, COUNT(o.id) AS nombre')
            ->where('o.statut = :actif')
            ->setParameter('actif', StatutOuverture::Actif)
            ->groupBy('salle, o.type')
            ->getQuery()
            ->getArrayResult();

        $resultat = [];
        foreach ($lignes as $ligne) {
            $type = $ligne['type'] instanceof TypeOuverture ? $ligne['type']->value : $ligne['type'];
            $resultat[(int) $ligne['salle']][$type] = (int) $ligne['nombre'];
        }

        return $resultat;
    }
}
