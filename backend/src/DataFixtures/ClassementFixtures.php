<?php

namespace App\DataFixtures;

use App\Entity\Enum\TypeOuverture;
use App\Service\CalculClassement;
use Doctrine\Bundle\FixturesBundle\Fixture;
use Doctrine\Common\DataFixtures\DependentFixtureInterface;
use Doctrine\Persistence\ObjectManager;

/**
 * Classement Alti Ligue des 7 derniers jours, calculé à partir des grimpes des fixtures
 * (même calcul que la commande app:classement:calculer).
 */
class ClassementFixtures extends Fixture implements DependentFixtureInterface
{
    private const JOURS = 7;

    public function __construct(private CalculClassement $calcul)
    {
    }

    public function getDependencies(): array
    {
        return [SeanceFixtures::class];
    }

    public function load(ObjectManager $manager): void
    {
        for ($j = self::JOURS - 1; $j >= 0; --$j) {
            foreach (TypeOuverture::cases() as $type) {
                $this->calcul->calculer($type, DemoData::aujourdhui()->modify('-' . $j . ' days'));
            }
        }
    }
}
