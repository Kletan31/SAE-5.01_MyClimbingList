<?php

namespace App\DataFixtures;

use App\Entity\Enum\StatutOuverture;
use App\Entity\Enum\TypeOuverture;
use App\Entity\Ouverture;
use App\Entity\Propriete;
use App\Entity\Salle;
use Doctrine\Bundle\FixturesBundle\Fixture;
use Doctrine\Common\DataFixtures\DependentFixtureInterface;
use Doctrine\Persistence\ObjectManager;

/**
 * Ouvertures reprises du data.json du front : leurs relais correspondent aux zones des plans SVG.
 * Une partie des plus anciennes est démontée.
 */
class OuvertureFixtures extends Fixture implements DependentFixtureInterface
{
    private const COULEURS_HEX = [
        'Rose' => '#f48fb1',
        'Jaune' => '#fdd835',
        'Bleu' => '#1e88e5',
        'Verte' => '#43a047',
        'Orange' => '#fb8c00',
        'Violet' => '#8e24aa',
        'Blanc' => '#ffffff',
        'Rouge' => '#e53935',
        'Noir' => '#212121',
        'Gris' => '#9e9e9e',
        'Marron' => '#6d4c41',
    ];

    private const OUVREURS = ['Équipe Altissimo', 'Romain', 'Sarah', 'Antoine', 'Clara', 'Mehdi', 'Équipe invitée'];

    private const NOMS = [
        'La Dalle Zen', 'Coup de Bourre', 'Le Grand Toit', 'Petit Prince', 'Croque Monsieur', 'Fissure Express',
        'Mamie Rando', 'Le Dièdre Infernal', 'Tic Tac', 'Bonne Pioche', 'Gros Bras', 'Pas de Souci',
    ];

    // Une ouverture plus ancienne que ce nombre de jours peut être démontée
    private const AGE_DEMONTAGE = 60;

    public function getDependencies(): array
    {
        return [ReferentielFixtures::class];
    }

    public function load(ObjectManager $manager): void
    {
        $faker = DemoData::faker(2);
        $aujourdhui = DemoData::aujourdhui();
        $limiteDemontage = $aujourdhui->modify('-' . self::AGE_DEMONTAGE . ' days');

        foreach (DemoData::lireJson('ouvertures.json') as $donnees) {
            $type = TypeOuverture::from($donnees['type']);
            $dateCreation = DemoData::recaler($donnees['date_creation']);

            $ouverture = (new Ouverture())
                ->setSalle($this->getReference(DemoData::refSalle($donnees['salle_id']), Salle::class))
                ->setType($type)
                ->setPropriete($this->propriete($type, $donnees['propriete_id']))
                ->setCotation($donnees['cotation'])
                ->setCouleur($donnees['couleur'])
                ->setCouleurHex(self::COULEURS_HEX[$donnees['couleur']] ?? null)
                ->setStyle($donnees['style'] ?? null)
                ->setRelais($donnees['relais'] ?? null)
                ->setSecteur($donnees['secteur'] ?? null)
                ->setEnTete($donnees['en_tete'] ?? false)
                ->setDateCreation($dateCreation)
                ->setOuvreur($faker->randomElement(self::OUVREURS))
                ->setNom($faker->boolean(20) ? $faker->randomElement(self::NOMS) : null);

            if ($dateCreation < $limiteDemontage && $faker->boolean(25)) {
                $demontage = $dateCreation->modify('+' . $faker->numberBetween(45, 75) . ' days');
                $ouverture->setStatut(StatutOuverture::Demonte)
                    ->setDateDemontage(min($demontage, $aujourdhui->modify('-1 day')));
            }

            $manager->persist($ouverture);
            $this->addReference(DemoData::refOuverture($donnees['id']), $ouverture);
        }

        $manager->flush();
    }

    // Les blocs ont la propriété "bloc", les voies "resi" ou "conti"
    private function propriete(TypeOuverture $type, int $idFront): Propriete
    {
        $id = match (true) {
            $type === TypeOuverture::Bloc => 3,
            $idFront === 3 => 1,
            default => $idFront,
        };

        return $this->getReference('propriete-' . $id, Propriete::class);
    }
}
