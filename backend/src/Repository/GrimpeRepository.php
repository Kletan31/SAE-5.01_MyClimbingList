<?php

namespace App\Repository;

use App\Entity\Enum\StatutOuverture;
use App\Entity\Enum\TypeOuverture;
use App\Entity\Grimpe;
use App\Entity\Ouverture;
use App\Entity\Utilisateur;
use Doctrine\Bundle\DoctrineBundle\Repository\ServiceEntityRepository;
use Doctrine\Persistence\ManagerRegistry;

/**
 * @extends ServiceEntityRepository<Grimpe>
 */
class GrimpeRepository extends ServiceEntityRepository
{
    public function __construct(ManagerRegistry $registry)
    {
        parent::__construct($registry, Grimpe::class);
    }

    /**
     * Carnet : statistiques cumulées de l'utilisateur pour chaque ligne grimpée.
     *
     * @return list<array{ligne: Ouverture, nb_seances: int, montees: int, tops: int, flash: bool, montees_tete: int, tops_tete: int, flash_tete: bool, premiere_date: \DateTimeImmutable, derniere_date: \DateTimeImmutable}>
     */
    public function carnet(Utilisateur $utilisateur, ?int $salleId = null, ?TypeOuverture $type = null): array
    {
        $qb = $this->getEntityManager()->createQueryBuilder()
            ->select('o AS ligne')
            ->addSelect('COUNT(DISTINCT s.id) AS nb_seances')
            ->addSelect('SUM(g.montee) AS montees, SUM(g.top) AS tops, MAX(g.flash) AS flash')
            ->addSelect('SUM(g.monteeTete) AS montees_tete, SUM(g.topTete) AS tops_tete, MAX(g.flashTete) AS flash_tete')
            ->addSelect('MIN(s.dateSeance) AS premiere_date, MAX(s.dateSeance) AS derniere_date')
            ->from(Ouverture::class, 'o')
            ->join(Grimpe::class, 'g', 'WITH', 'g.ouverture = o')
            ->join('g.seance', 's')
            ->where('s.utilisateur = :utilisateur')
            ->setParameter('utilisateur', $utilisateur)
            ->groupBy('o.id')
            ->orderBy('derniere_date', 'DESC');

        if ($salleId !== null) {
            $qb->andWhere('IDENTITY(o.salle) = :salle')->setParameter('salle', $salleId);
        }
        if ($type !== null) {
            $qb->andWhere('o.type = :type')->setParameter('type', $type);
        }

        return array_map(fn (array $ligne) => [
            'ligne' => $ligne['ligne'],
            'nb_seances' => (int) $ligne['nb_seances'],
            'montees' => (int) $ligne['montees'],
            'tops' => (int) $ligne['tops'],
            'flash' => (bool) $ligne['flash'],
            'montees_tete' => (int) $ligne['montees_tete'],
            'tops_tete' => (int) $ligne['tops_tete'],
            'flash_tete' => (bool) $ligne['flash_tete'],
            'premiere_date' => new \DateTimeImmutable((string) $ligne['premiere_date']),
            'derniere_date' => new \DateTimeImmutable((string) $ligne['derniere_date']),
        ], $qb->getQuery()->getResult());
    }

    /**
     * Nombre de lignes actives réussies (au moins un top) par l'utilisateur, par salle et par type.
     *
     * @return array<int, array<string, int>> [salle_id => [type => nombre]]
     */
    public function lignesReussiesParSalle(Utilisateur $utilisateur): array
    {
        $lignes = $this->getEntityManager()->createQuery(
            'SELECT IDENTITY(o.salle) AS salle, o.type AS type, COUNT(DISTINCT o.id) AS nombre
             FROM App\Entity\Grimpe g JOIN g.ouverture o JOIN g.seance s
             WHERE s.utilisateur = :utilisateur AND o.statut = :actif AND (g.top > 0 OR g.topTete > 0)
             GROUP BY salle, o.type'
        )->setParameters(['utilisateur' => $utilisateur, 'actif' => StatutOuverture::Actif])->getArrayResult();

        $resultat = [];
        foreach ($lignes as $ligne) {
            $type = $ligne['type'] instanceof TypeOuverture ? $ligne['type']->value : $ligne['type'];
            $resultat[(int) $ligne['salle']][$type] = (int) $ligne['nombre'];
        }

        return $resultat;
    }
}
