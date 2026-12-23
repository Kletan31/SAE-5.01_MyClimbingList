<?php

namespace App\Service;

use App\Entity\Classement;
use App\Entity\Enum\StatutUtilisateur;
use App\Entity\Enum\TypeOuverture;
use App\Entity\Utilisateur;
use App\Util\Cotation;
use Doctrine\ORM\EntityManagerInterface;

/**
 * Calcule et enregistre le classement Alti Ligue d'un jour, pour une discipline.
 *
 * Formule provisoire (la vraie est à demander à Altissimo) :
 * score = moyenne des 10 meilleures cotations réussies (0 si moins de 10) × 23, soit environ 1700 pour un grimpeur en 7b.
 * "en_progression" compare le rang à celui du classement précédent enregistré.
 */
class CalculClassement
{
    public const NB_MEILLEURES = 10;
    public const COEFFICIENT = 23;

    public function __construct(private EntityManagerInterface $em)
    {
    }

    /**
     * Remplace le classement existant de ce jour et de cette discipline.
     *
     * @return int nombre de grimpeurs classés
     */
    public function calculer(TypeOuverture $type, \DateTimeImmutable $date): int
    {
        $date = $date->setTime(0, 0);
        $this->em->createQuery('DELETE FROM App\Entity\Classement c WHERE c.type = :type AND c.date = :date')
            ->setParameter('type', $type)
            ->setParameter('date', $date)
            ->execute();

        $rangsPrecedents = $this->rangsPrecedents($type, $date);
        $lignes = $this->scores($type, $date);

        foreach ($lignes as $index => $ligne) {
            $rang = $index + 1;
            $precedent = $rangsPrecedents[$ligne['utilisateur']->getId()] ?? null;

            $this->em->persist((new Classement())
                ->setType($type)
                ->setDate($date)
                ->setRang($rang)
                ->setUtilisateur($ligne['utilisateur'])
                ->setSalle($ligne['utilisateur']->getSalleFavorite())
                ->setScore($ligne['score'])
                ->setTop($ligne['top'])
                ->setCotationMax($ligne['cotation_max'])
                ->setEnProgression($precedent !== null && $rang < $precedent));
        }
        $this->em->flush();

        return count($lignes);
    }

    /**
     * @return list<array{utilisateur: Utilisateur, score: int, top: int, cotation_max: string}> triées par score décroissant
     */
    private function scores(TypeOuverture $type, \DateTimeImmutable $date): array
    {
        // Lignes distinctes réussies par chaque grimpeur actif jusqu'à cette date
        $tops = $this->em->createQuery(
            'SELECT DISTINCT IDENTITY(s.utilisateur) AS utilisateur, o.id AS ligne, o.cotation AS cotation
             FROM App\Entity\Grimpe g JOIN g.seance s JOIN g.ouverture o JOIN s.utilisateur u
             WHERE o.type = :type AND s.dateSeance <= :date AND u.statut = :actif AND (g.top > 0 OR g.topTete > 0)'
        )
            ->setParameter('type', $type)
            ->setParameter('date', $date)
            ->setParameter('actif', StatutUtilisateur::Actif)
            ->getArrayResult();

        $cotations = [];
        foreach ($tops as $top) {
            $cotations[(int) $top['utilisateur']][$top['ligne']] = $top['cotation'];
        }

        $utilisateurs = [];
        foreach ($this->em->getRepository(Utilisateur::class)->findBy(['id' => array_keys($cotations)]) as $utilisateur) {
            $utilisateurs[$utilisateur->getId()] = $utilisateur;
        }

        $lignes = [];
        foreach ($cotations as $id => $liste) {
            usort($liste, fn (string $a, string $b) => Cotation::comparer($b, $a));
            $meilleures = array_map(fn (string $c) => Cotation::valeur($c) ?? 0, array_slice($liste, 0, self::NB_MEILLEURES));

            $lignes[] = [
                'utilisateur' => $utilisateurs[$id],
                'score' => (int) round(array_sum($meilleures) / self::NB_MEILLEURES * self::COEFFICIENT),
                'top' => count($liste),
                'cotation_max' => $liste[0],
            ];
        }

        usort($lignes, fn (array $a, array $b) => [$b['score'], $b['top']] <=> [$a['score'], $a['top']]);

        return $lignes;
    }

    /**
     * @return array<int, int> rang par id d'utilisateur, dans le dernier classement avant cette date
     */
    private function rangsPrecedents(TypeOuverture $type, \DateTimeImmutable $date): array
    {
        $lignes = $this->em->createQuery(
            'SELECT IDENTITY(c.utilisateur) AS utilisateur, c.rang AS rang FROM App\Entity\Classement c
             WHERE c.type = :type AND c.date = (
                 SELECT MAX(c2.date) FROM App\Entity\Classement c2 WHERE c2.type = :type AND c2.date < :date
             )'
        )
            ->setParameter('type', $type)
            ->setParameter('date', $date)
            ->getArrayResult();

        return array_column($lignes, 'rang', 'utilisateur');
    }
}
