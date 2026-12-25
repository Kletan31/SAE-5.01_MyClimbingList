<?php

namespace App\DataFixtures;

use App\Entity\Contest;
use App\Entity\ContestInscription;
use App\Entity\ContestResultat;
use App\Entity\Enum\StatutContest;
use App\Entity\Enum\StatutInscription;
use App\Entity\Enum\StatutOuverture;
use App\Entity\Enum\TypeOuverture;
use App\Entity\Ouverture;
use App\Entity\Salle;
use App\Entity\Utilisateur;
use Doctrine\Bundle\FixturesBundle\Fixture;
use Doctrine\Common\DataFixtures\DependentFixtureInterface;
use Doctrine\Persistence\ObjectManager;
use Faker\Generator;

/**
 * Contests du front (permanents par plage de cotations, évènementiels par liste d'ouvertures),
 * plus un contest en cours et un à venir, avec inscriptions et résultats.
 */
class ContestFixtures extends Fixture implements DependentFixtureInterface
{
    // Les comptes du front participent aux contests permanents dans leur salle favorite
    private const PARTICIPANTS_FRONT = ['lea_d', 'xouxou', 'cam_grimpe', 'hugo_p', 'ines_d', 'tomtom'];

    private Generator $faker;

    /** @var array<int, list<Ouverture>> ouvertures par id de salle */
    private array $ouverturesParSalle = [];

    /** @var list<Utilisateur> */
    private array $grimpeurs = [];

    public function getDependencies(): array
    {
        return [UtilisateurFixtures::class, OuvertureFixtures::class];
    }

    public function load(ObjectManager $manager): void
    {
        $this->faker = DemoData::faker(4);
        foreach ($manager->getRepository(Ouverture::class)->findBy([], ['id' => 'ASC']) as $ouverture) {
            $this->ouverturesParSalle[$ouverture->getSalle()->getId()][] = $ouverture;
        }
        $this->grimpeurs = array_values(array_filter(
            $manager->getRepository(Utilisateur::class)->findBy([], ['id' => 'ASC']),
            fn (Utilisateur $u) => $u->isActif() && $u->getRoles() === ['ROLE_USER'],
        ));
        $direction = $manager->getRepository(Utilisateur::class)->findOneBy(['email' => 'direction@mcl.test']);

        $contests = array_map(fn (array $d) => $this->depuisLeFront($d), DemoData::lireJson('contests.json'));
        $contests[] = $this->contestEnCours();
        $contests[] = $this->openAVenir();

        foreach ($contests as $contest) {
            $contest->setCreePar($direction);
            $this->inscrire($contest);
            $manager->persist($contest);
            foreach ($contest->getInscriptions() as $inscription) {
                $this->ajouterResultats($manager, $inscription);
            }
        }

        $manager->flush();
    }

    /**
     * @param array<string, mixed> $donnees
     */
    private function depuisLeFront(array $donnees): Contest
    {
        $contest = (new Contest())
            ->setNom($donnees['nom'])
            ->setDescription($donnees['description'] ?? null)
            ->setDiscipline(TypeOuverture::from($donnees['type']))
            ->setCotationMin($donnees['cotation_min'] ?? null)
            ->setCotationMax($donnees['cotation_max'] ?? null)
            ->setPayant($donnees['payant'] ?? false);

        foreach ($donnees['id_salles'] ?? [] as $idSalle) {
            $contest->addSalle($this->getReference(DemoData::refSalle($idSalle), Salle::class));
        }

        if (isset($donnees['date_fin'])) {
            $contest->setDateDebut(DemoData::recaler($donnees['date_debut']))
                ->setDateFin(DemoData::recaler($donnees['date_fin']))
                ->setAvecZone($contest->getDiscipline() === TypeOuverture::Bloc);
            $this->choisirOuvertures($contest, $donnees['id_lignes'] ?? []);
        }

        return $contest;
    }

    /**
     * Reprend les ouvertures du front qui sont bien dans les salles du contest ;
     * à défaut, en choisit dans ces salles.
     *
     * @param list<int> $idsFront
     */
    private function choisirOuvertures(Contest $contest, array $idsFront): void
    {
        foreach ($idsFront as $id) {
            $ouverture = $this->getReference(DemoData::refOuverture($id), Ouverture::class);
            if ($ouverture->getType() === $contest->getDiscipline() && $contest->isProposeDans($ouverture->getSalle())) {
                $contest->addOuverture($ouverture);
            }
        }

        if ($contest->getOuvertures()->isEmpty()) {
            foreach ($contest->getSalles() as $salle) {
                $possibles = array_filter(
                    $this->ouverturesParSalle[$salle->getId()] ?? [],
                    fn (Ouverture $o) => $o->getType() === $contest->getDiscipline()
                        && $o->getDateCreation() <= $contest->getDateDebut(),
                );
                foreach ($this->faker->randomElements($possibles, min(count($possibles), 6)) as $ouverture) {
                    $contest->addOuverture($ouverture);
                }
            }
        }
    }

    private function contestEnCours(): Contest
    {
        $aujourdhui = DemoData::aujourdhui();
        $contest = (new Contest())
            ->setNom('Contest de Noël')
            ->setDescriptionCourte('6 blocs, 5 essais max par bloc')
            ->setDescription('Contest de bloc ouvert à tous pendant les fêtes. Zones comptées.')
            ->setDiscipline(TypeOuverture::Bloc)
            ->setDateDebut($aujourdhui->modify('-3 days'))
            ->setDateFin($aujourdhui->modify('+4 days'))
            ->setAvecZone(true)
            ->addSalle($this->getReference(DemoData::refSalle(1), Salle::class));
        $this->choisirOuvertures($contest, []);

        return $contest;
    }

    private function openAVenir(): Contest
    {
        $aujourdhui = DemoData::aujourdhui();
        $contest = (new Contest())
            ->setNom('Open Altissimo Toulouse')
            ->setDescriptionCourte('Open voie des salles toulousaines')
            ->setDescription('Open de difficulté sur les voies du 5a au 7c. Inscription payante, validée par le staff.')
            ->setDiscipline(TypeOuverture::Voie)
            ->setDateDebut($aujourdhui->modify('+20 days'))
            ->setDateFin($aujourdhui->modify('+21 days'))
            ->setCotationMin('5a')
            ->setCotationMax('7c')
            ->setPayant(true)
            ->setAvecDegaines(true)
            ->setMaxParticipants(60);
        foreach ([1, 4, 9] as $idSalle) {
            $contest->addSalle($this->getReference(DemoData::refSalle($idSalle), Salle::class));
        }

        return $contest;
    }

    private function inscrire(Contest $contest): void
    {
        $dejaInscrits = [];

        if ($contest->isPermanent()) {
            foreach ($this->grimpeurs as $grimpeur) {
                if (in_array($grimpeur->getNomUtilisateur(), self::PARTICIPANTS_FRONT, true)) {
                    $this->ajouterInscription($contest, $grimpeur, $dejaInscrits);
                }
            }
        }

        $interesses = array_filter(
            $this->grimpeurs,
            fn (Utilisateur $g) => $g->getSalleFavorite() !== null && $contest->isProposeDans($g->getSalleFavorite()),
        );
        $nombre = min(count($interesses), $this->faker->numberBetween(6, 20));
        foreach ($this->faker->randomElements($interesses, $nombre) as $grimpeur) {
            $this->ajouterInscription($contest, $grimpeur, $dejaInscrits);
        }
    }

    /**
     * @param array<int, true> $dejaInscrits
     */
    private function ajouterInscription(Contest $contest, Utilisateur $grimpeur, array &$dejaInscrits): void
    {
        $salle = $grimpeur->getSalleFavorite();
        if (isset($dejaInscrits[$grimpeur->getId()]) || $salle === null || !$contest->isProposeDans($salle)) {
            return;
        }
        $dejaInscrits[$grimpeur->getId()] = true;

        $statut = $contest->isPayant()
            ? $this->faker->randomElement([StatutInscription::Valide, StatutInscription::Valide, StatutInscription::EnAttente, StatutInscription::Refuse])
            : StatutInscription::Valide;

        $contest->addInscription((new ContestInscription())
            ->setUtilisateur($grimpeur)
            ->setSalle($salle)
            ->setStatut($statut));
    }

    private function ajouterResultats(ObjectManager $manager, ContestInscription $inscription): void
    {
        $contest = $inscription->getContest();
        if ($inscription->getStatut() !== StatutInscription::Valide || $contest->getStatut() === StatutContest::AVenir) {
            return;
        }

        $concernees = array_filter(
            $this->ouverturesParSalle[$inscription->getSalle()->getId()] ?? [],
            fn (Ouverture $o) => $contest->concerne($o)
                && ($contest->isPermanent() ? $o->getStatut() === StatutOuverture::Actif : true),
        );
        $nombre = $contest->isPermanent()
            ? min(count($concernees), $this->faker->numberBetween(2, 12))
            : (int) ceil(count($concernees) * $this->faker->randomFloat(2, 0.3, 1));

        foreach ($this->faker->randomElements($concernees, $nombre) as $ouverture) {
            $zoneSeulement = $contest->isAvecZone() && $this->faker->boolean(25);
            $manager->persist((new ContestResultat())
                ->setContest($contest)
                ->setUtilisateur($inscription->getUtilisateur())
                ->setOuverture($ouverture)
                ->setTop(!$zoneSeulement)
                ->setZone($contest->isAvecZone()));
        }
    }
}
