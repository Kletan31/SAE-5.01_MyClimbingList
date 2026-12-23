<?php

namespace App\DataFixtures;

use App\Entity\Enum\StatutUtilisateur;
use App\Entity\Salle;
use App\Entity\Utilisateur;
use Doctrine\Bundle\FixturesBundle\Fixture;
use Doctrine\Common\DataFixtures\DependentFixtureInterface;
use Doctrine\Persistence\ObjectManager;
use Symfony\Component\PasswordHasher\Hasher\UserPasswordHasherInterface;

/**
 * Comptes de démonstration : direction, staff par région, comptes du front et grimpeurs inventés.
 * Tous ont le mot de passe DemoData::MOT_DE_PASSE.
 */
class UtilisateurFixtures extends Fixture implements DependentFixtureInterface
{
    public const NB_GRIMPEURS_INVENTES = 50;

    // Comptes utilisés par les maquettes du front : pseudo => [prénom, nom, email, genre, salle favorite]
    private const COMPTES_FRONT = [
        'lea_d' => ['Léa', 'Dupont', 'lea@example.com', 'F', 1],
        'xouxou' => ['Xavier', 'Martin', 'xouxou@example.com', 'M', 1],
        'cam_grimpe' => ['Camille', 'Bernard', 'cam_grimpe@example.com', 'F', 2],
        'hugo_p' => ['Hugo', 'Petit', 'hugo_p@example.com', 'M', 4],
        'ines_d' => ['Inès', 'Durand', 'ines_d@example.com', 'F', 5],
        'tomtom' => ['Tom', 'Moreau', 'tomtom@example.com', 'M', 3],
    ];

    // Pseudos du classement Alti Ligue du front : des grimpeurs confirmés
    public const GRIMPEURS_FORTS = [
        'NicoT' => 4,
        'Le_G' => 2,
        'paulin' => 6,
        'Makss' => 1,
        'QuentinG' => 5,
        'Lorraine' => 10,
    ];

    // Staff : email => [prénom, nom, salles gérées]
    private const STAFF = [
        'staff.toulouse@mcl.test' => ['Julie', 'Roux', [1, 3, 4, 9]],
        'staff.montpellier@mcl.test' => ['Karim', 'Benali', [2, 5]],
        'staff.metz@mcl.test' => ['Pauline', 'Schmitt', [7, 10]],
        'staff.sud@mcl.test' => ['Lucas', 'Garcia', [6, 8]],
        'staff.ouest@mcl.test' => ['Manon', 'Lefèvre', [11, 13]],
        'staff.lisboa@mcl.test' => ['João', 'Silva', [12]],
    ];

    public function __construct(private UserPasswordHasherInterface $hasher)
    {
    }

    public function getDependencies(): array
    {
        return [ReferentielFixtures::class];
    }

    public function load(ObjectManager $manager): void
    {
        $faker = DemoData::faker(1);
        $hash = $this->hasher->hashPassword(new Utilisateur(), DemoData::MOT_DE_PASSE);
        $aujourdhui = DemoData::aujourdhui();

        $direction = $this->creer('direction@mcl.test', 'direction', $hash)
            ->setPrenom('Pierre')
            ->setNom('Altissimo')
            ->setRoles(['ROLE_DIRECTION'])
            ->setDateInscription($aujourdhui->modify('-1 year'));
        $manager->persist($direction);

        foreach (self::STAFF as $email => [$prenom, $nom, $salles]) {
            $staff = $this->creer($email, explode('@', $email)[0], $hash)
                ->setPrenom($prenom)
                ->setNom($nom)
                ->setRoles(['ROLE_STAFF'])
                ->setDateInscription($aujourdhui->modify('-1 year'));
            foreach ($salles as $idSalle) {
                $staff->addSalleGeree($this->salle($idSalle));
            }
            $manager->persist($staff);
        }

        foreach (self::COMPTES_FRONT as $pseudo => [$prenom, $nom, $email, $genre, $idSalle]) {
            $manager->persist($this->creer($email, $pseudo, $hash)
                ->setPrenom($prenom)
                ->setNom($nom)
                ->setGenre($genre)
                ->setSalleFavorite($this->salle($idSalle))
                ->setDateInscription($aujourdhui->modify('-' . $faker->numberBetween(90, 140) . ' days')));
        }

        foreach (self::GRIMPEURS_FORTS as $pseudo => $idSalle) {
            $manager->persist($this->creer(strtolower($pseudo) . '@example.com', $pseudo, $hash)
                ->setPrenom($faker->firstName())
                ->setNom($faker->lastName())
                ->setGenre($faker->randomElement(['M', 'F']))
                ->setSalleFavorite($this->salle($idSalle))
                ->setDateInscription($aujourdhui->modify('-' . $faker->numberBetween(200, 365) . ' days')));
        }

        for ($i = 1; $i <= self::NB_GRIMPEURS_INVENTES; ++$i) {
            $genre = $faker->randomElement(['M', 'F', 'M', 'F', null]);
            $prenom = $faker->firstName($genre === 'F' ? 'female' : 'male');
            $nom = $faker->lastName();
            $idSalle = $faker->numberBetween(1, count(DemoData::SALLES));
            $pseudo = substr($this->pseudo($prenom, $nom, $i), 0, 50);

            $grimpeur = $this->creer($pseudo . '@example.com', $pseudo, $hash)
                ->setPrenom($prenom)
                ->setNom($nom)
                ->setGenre($genre)
                ->setLangue($idSalle === 12 ? 'pt' : $faker->randomElement(['fr', 'fr', 'fr', 'fr', 'en']))
                ->setSalleFavorite($faker->boolean(90) ? $this->salle($idSalle) : null)
                ->setDateInscription($aujourdhui->modify('-' . $faker->numberBetween(1, 365) . ' days'));

            // Quelques comptes désinscrits et un anonymisé, pour la gestion des statuts
            if ($i % 17 === 0) {
                $grimpeur->setStatut(StatutUtilisateur::Desinscrit);
            } elseif ($i === self::NB_GRIMPEURS_INVENTES) {
                $grimpeur->setStatut(StatutUtilisateur::Anonymise)
                    ->setPrenom(null)
                    ->setNom(null)
                    ->setGenre(null)
                    ->setEmail('anonyme-' . $i . '@mcl.invalid')
                    ->setNomUtilisateur('anonyme-' . $i);
            }

            $manager->persist($grimpeur);
        }

        $manager->flush();
    }

    private function creer(string $email, string $pseudo, string $hash): Utilisateur
    {
        return (new Utilisateur())
            ->setEmail($email)
            ->setNomUtilisateur($pseudo)
            ->setPassword($hash);
    }

    private function salle(int $idFront): Salle
    {
        return $this->getReference(DemoData::refSalle($idFront), Salle::class);
    }

    // Pseudo unique, lisible et sans accents : "camille.r12"
    private function pseudo(string $prenom, string $nom, int $numero): string
    {
        $ascii = strtolower((string) iconv('UTF-8', 'ASCII//TRANSLIT', $prenom . '.' . mb_substr($nom, 0, 1)));

        return preg_replace('/[^a-z.]/', '', $ascii) . $numero;
    }
}
