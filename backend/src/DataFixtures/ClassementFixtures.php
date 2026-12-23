<?php

namespace App\DataFixtures;

use App\Entity\Classement;
use App\Entity\Enum\TypeOuverture;
use App\Entity\Utilisateur;
use App\Util\Cotation;
use Doctrine\Bundle\FixturesBundle\Fixture;
use Doctrine\Common\DataFixtures\DependentFixtureInterface;
use Doctrine\ORM\EntityManagerInterface;
use Doctrine\Persistence\ObjectManager;

/**
 * Classement Alti Ligue des 7 derniers jours, calculé à partir des grimpes des fixtures.
 *
 * Formule provisoire (la vraie est à demander à Altissimo) :
 * score = moyenne des 10 meilleures cotations réussies (0 si moins de 10) × 23, soit environ 1700 pour un grimpeur en 7b.
 */
class ClassementFixtures extends Fixture implements DependentFixtureInterface
{
    private const JOURS = 7;
    private const NB_MEILLEURES = 10;
    private const COEFFICIENT = 23;

    public function getDependencies(): array
    {
        return [SeanceFixtures::class];
    }

    public function load(ObjectManager $manager): void
    {
        \assert($manager instanceof EntityManagerInterface);

        $tops = $manager->createQuery(
            'SELECT IDENTITY(s.utilisateur) AS utilisateur, o.id AS ouverture, o.type AS type, o.cotation AS cotation, s.dateSeance AS date
             FROM App\Entity\Grimpe g JOIN g.seance s JOIN g.ouverture o
             WHERE g.top > 0 OR g.topTete > 0
             ORDER BY s.dateSeance ASC'
        )->getArrayResult();

        // Selon la version de Doctrine, les scalaires peuvent arriver bruts (chaîne) : on normalise
        $tops = array_map(fn (array $t) => [
            ...$t,
            'type' => $t['type'] instanceof TypeOuverture ? $t['type'] : TypeOuverture::from($t['type']),
            'date' => $t['date'] instanceof \DateTimeImmutable ? $t['date'] : new \DateTimeImmutable($t['date']),
        ], $tops);

        $utilisateurs = [];
        foreach ($manager->getRepository(Utilisateur::class)->findBy([], ['id' => 'ASC']) as $utilisateur) {
            if ($utilisateur->isActif()) {
                $utilisateurs[$utilisateur->getId()] = $utilisateur;
            }
        }

        foreach (TypeOuverture::cases() as $type) {
            $rangsPrecedents = [];
            for ($j = self::JOURS - 1; $j >= 0; --$j) {
                $date = DemoData::aujourdhui()->modify('-' . $j . ' days');
                $lignes = $this->calculer($tops, $type, $date, $utilisateurs);

                foreach ($lignes as $rang => $ligne) {
                    $utilisateur = $utilisateurs[$ligne['utilisateur']];
                    $precedent = $rangsPrecedents[$ligne['utilisateur']] ?? null;

                    $manager->persist((new Classement())
                        ->setType($type)
                        ->setDate($date)
                        ->setRang($rang + 1)
                        ->setUtilisateur($utilisateur)
                        ->setSalle($utilisateur->getSalleFavorite())
                        ->setScore($ligne['score'])
                        ->setTop($ligne['top'])
                        ->setCotationMax($ligne['cotationMax'])
                        ->setEnProgression($precedent !== null && $rang + 1 < $precedent));
                }

                $rangsPrecedents = [];
                foreach ($lignes as $rang => $ligne) {
                    $rangsPrecedents[$ligne['utilisateur']] = $rang + 1;
                }
            }
        }

        $manager->flush();
    }

    /**
     * @param list<array{utilisateur: int, ouverture: int, type: TypeOuverture, cotation: string, date: \DateTimeImmutable}> $tops
     * @param array<int, Utilisateur> $utilisateurs
     *
     * @return list<array{utilisateur: int, score: int, top: int, cotationMax: string}> triées par score décroissant
     */
    private function calculer(array $tops, TypeOuverture $type, \DateTimeImmutable $date, array $utilisateurs): array
    {
        // Ouvertures distinctes réussies par grimpeur jusqu'à cette date
        $reussites = [];
        foreach ($tops as $top) {
            if ($top['type'] === $type && $top['date'] <= $date && isset($utilisateurs[$top['utilisateur']])) {
                $reussites[$top['utilisateur']][$top['ouverture']] = $top['cotation'];
            }
        }

        $lignes = [];
        foreach ($reussites as $utilisateur => $cotations) {
            usort($cotations, fn (string $a, string $b) => Cotation::comparer($b, $a));
            $meilleures = array_map(fn (string $c) => Cotation::valeur($c) ?? 0, array_slice($cotations, 0, self::NB_MEILLEURES));

            $lignes[] = [
                'utilisateur' => $utilisateur,
                'score' => (int) round(array_sum($meilleures) / self::NB_MEILLEURES * self::COEFFICIENT),
                'top' => count($cotations),
                'cotationMax' => $cotations[0],
            ];
        }

        usort($lignes, fn (array $a, array $b) => [$b['score'], $b['top']] <=> [$a['score'], $a['top']]);

        return $lignes;
    }
}
