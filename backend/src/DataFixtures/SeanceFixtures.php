<?php

namespace App\DataFixtures;

use App\Entity\Grimpe;
use App\Entity\Ouverture;
use App\Entity\Salle;
use App\Entity\Seance;
use App\Entity\Suivi;
use App\Entity\Utilisateur;
use App\Util\Cotation;
use Doctrine\Bundle\FixturesBundle\Fixture;
use Doctrine\Common\DataFixtures\DependentFixtureInterface;
use Doctrine\Persistence\ObjectManager;
use Faker\Generator;

/**
 * Séances et grimpes des grimpeurs, cohérentes avec leur niveau et avec les ouvertures présentes ce jour-là.
 * Ajoute aussi les suivis (partage des séances avec une salle).
 */
class SeanceFixtures extends Fixture implements DependentFixtureInterface
{
    // Période couverte par l'historique des séances
    private const JOURS_HISTORIQUE = 120;

    private Generator $faker;

    /** @var array<int, list<Ouverture>> ouvertures par id de salle */
    private array $ouverturesParSalle = [];

    public function getDependencies(): array
    {
        return [UtilisateurFixtures::class, OuvertureFixtures::class];
    }

    public function load(ObjectManager $manager): void
    {
        $this->faker = DemoData::faker(3);

        foreach ($manager->getRepository(Ouverture::class)->findBy([], ['id' => 'ASC']) as $ouverture) {
            $this->ouverturesParSalle[$ouverture->getSalle()->getId()][] = $ouverture;
        }
        $salles = $manager->getRepository(Salle::class)->findBy([], ['id' => 'ASC']);

        foreach ($this->grimpeurs($manager) as $grimpeur) {
            $niveau = $this->niveau($grimpeur);
            $grimpeEnTete = $this->faker->boolean(70);

            foreach ($this->datesDeSeance($grimpeur) as $date) {
                $salle = $grimpeur->getSalleFavorite() !== null && $this->faker->boolean(80)
                    ? $grimpeur->getSalleFavorite()
                    : $this->faker->randomElement($salles);

                $seance = $this->seance($grimpeur, $salle, $date, $niveau, $grimpeEnTete);
                if ($seance !== null) {
                    $manager->persist($seance);
                }
            }

            if ($grimpeur->getSalleFavorite() !== null && $this->faker->boolean(40)) {
                $manager->persist((new Suivi())->setUtilisateur($grimpeur)->setSalle($grimpeur->getSalleFavorite()));
            }
        }

        $manager->flush();
    }

    /**
     * Grimpeurs = comptes sans rôle staff ou direction.
     *
     * @return list<Utilisateur>
     */
    private function grimpeurs(ObjectManager $manager): array
    {
        return array_values(array_filter(
            $manager->getRepository(Utilisateur::class)->findBy([], ['id' => 'ASC']),
            fn (Utilisateur $u) => $u->getRoles() === ['ROLE_USER'],
        ));
    }

    // Niveau = valeur de cotation que le grimpeur réussit à coup sûr (60 = 6a, 70 = 7a)
    private function niveau(Utilisateur $grimpeur): int
    {
        if (array_key_exists($grimpeur->getNomUtilisateur(), UtilisateurFixtures::GRIMPEURS_FORTS)) {
            return $this->faker->numberBetween(72, 76);
        }

        return max(44, min(72, (int) round($this->faker->randomFloat(1, 50, 70))));
    }

    /**
     * @return list<\DateTimeImmutable>
     */
    private function datesDeSeance(Utilisateur $grimpeur): array
    {
        $aujourdhui = DemoData::aujourdhui();
        $debut = max($aujourdhui->modify('-' . self::JOURS_HISTORIQUE . ' days'), $grimpeur->getDateInscription()->setTime(0, 0));
        $joursDisponibles = (int) $debut->diff($aujourdhui)->days;
        if ($joursDisponibles < 1) {
            return [];
        }

        $assidu = array_key_exists($grimpeur->getNomUtilisateur(), UtilisateurFixtures::GRIMPEURS_FORTS);
        $nombre = min($joursDisponibles, $assidu ? $this->faker->numberBetween(25, 35) : $this->faker->numberBetween(4, 20));

        $jours = $this->faker->randomElements(range(0, $joursDisponibles), $nombre);
        sort($jours);

        return array_map(fn (int $j) => $debut->modify('+' . $j . ' days'), $jours);
    }

    private function seance(Utilisateur $grimpeur, Salle $salle, \DateTimeImmutable $date, int $niveau, bool $grimpeEnTete): ?Seance
    {
        // Ouvertures montées ce jour-là et pas trop dures pour le grimpeur
        $candidates = array_values(array_filter(
            $this->ouverturesParSalle[$salle->getId()] ?? [],
            fn (Ouverture $o) => $o->getDateCreation() <= $date
                && ($o->getDateDemontage() === null || $o->getDateDemontage() > $date)
                && (Cotation::valeur($o->getCotation()) ?? 0) <= $niveau + 4,
        ));
        if ($candidates === []) {
            return null;
        }

        $seance = (new Seance())->setUtilisateur($grimpeur)->setSalle($salle)->setDateSeance($date);
        $nombre = min(count($candidates), $this->faker->numberBetween(4, 10));

        foreach ($this->faker->randomElements($candidates, $nombre) as $ouverture) {
            $seance->addGrimpe($this->grimpe($ouverture, $niveau, $grimpeEnTete));
        }

        return $seance;
    }

    private function grimpe(Ouverture $ouverture, int $niveau, bool $grimpeEnTete): Grimpe
    {
        $ecart = (Cotation::valeur($ouverture->getCotation()) ?? $niveau) - $niveau;
        $chanceDeTop = match (true) {
            $ecart <= -4 => 98,
            $ecart <= 0 => 85,
            $ecart <= 2 => 50,
            default => 20,
        };

        $montee = $ecart <= -4 ? $this->faker->numberBetween(1, 2) : $this->faker->numberBetween(1, 4 + max(0, $ecart));
        $reussie = $this->faker->boolean($chanceDeTop);
        $top = $reussie ? $this->faker->numberBetween(1, $montee) : 0;
        $flash = $reussie && $montee === 1;

        $grimpe = (new Grimpe())->setOuverture($ouverture);
        if ($ouverture->isEnTete() && $grimpeEnTete) {
            return $grimpe->setMonteeTete($montee)->setTopTete($top)->setFlashTete($flash);
        }

        return $grimpe->setMontee($montee)->setTop($top)->setFlash($flash);
    }
}
