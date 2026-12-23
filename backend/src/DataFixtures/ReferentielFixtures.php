<?php

namespace App\DataFixtures;

use App\Entity\Propriete;
use App\Entity\Salle;
use Doctrine\Bundle\FixturesBundle\Fixture;
use Doctrine\Persistence\ObjectManager;

/**
 * Salles réelles d'Altissimo (images et plans dans public/uploads) et propriétés des ouvertures.
 */
class ReferentielFixtures extends Fixture
{
    // Propriétés du front : id => [nom, couleur]
    private const PROPRIETES = [
        1 => ['resi', '#ff0000'],
        2 => ['conti', '#3939ff'],
        3 => ['bloc', '#8e24aa'],
    ];

    public function load(ObjectManager $manager): void
    {
        foreach (DemoData::SALLES as $id => $donnees) {
            $salle = (new Salle())
                ->setNom($donnees['nom'])
                ->setVille($donnees['ville'])
                ->setPays($donnees['pays'])
                ->setImage($donnees['fichier'] . '.jpg')
                ->setPlan($donnees['fichier'] . '.svg');

            $manager->persist($salle);
            $this->addReference(DemoData::refSalle($id), $salle);
        }

        foreach (self::PROPRIETES as $id => [$nom, $couleur]) {
            $propriete = (new Propriete())->setNom($nom)->setCouleurHex($couleur);

            $manager->persist($propriete);
            $this->addReference('propriete-' . $id, $propriete);
        }

        $manager->flush();
    }
}
