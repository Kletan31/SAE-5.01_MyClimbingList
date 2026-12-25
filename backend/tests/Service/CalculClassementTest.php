<?php

namespace App\Tests\Service;

use App\Entity\Classement;
use App\Entity\Enum\StatutUtilisateur;
use App\Entity\Enum\TypeOuverture;
use App\Service\CalculClassement;
use App\Tests\ApiTestCase;

class CalculClassementTest extends ApiTestCase
{
    public function testRangsScoresEtProgression(): void
    {
        $salle = $this->creerSalle();
        $facile = $this->creerOuverture($salle, cotation: '5a', dateCreation: new \DateTimeImmutable('-60 days'));
        $dure = $this->creerOuverture($salle, cotation: '7a', dateCreation: new \DateTimeImmutable('-60 days'));
        $alice = $this->creerUtilisateur('alice@test.fr');
        $bob = $this->creerUtilisateur('bob@test.fr');
        $parti = $this->creerUtilisateur('parti@test.fr')->setStatut(StatutUtilisateur::Desinscrit);

        $this->creerSeance($alice, $salle, '-3 days', [$facile]);
        $this->creerSeance($bob, $salle, '-3 days', [$facile, $dure]);
        $this->creerSeance($alice, $salle, '-1 day', [$dure]);
        $this->creerSeance($parti, $salle, '-1 day', [$facile, $dure]);
        $this->creerSeance($alice, $salle, 'today', [$this->creerOuverture($salle, cotation: '7b', dateCreation: new \DateTimeImmutable('-60 days'))]);

        $calcul = static::getContainer()->get(CalculClassement::class);
        $hier = new \DateTimeImmutable('yesterday');
        $this->assertSame(2, $calcul->calculer(TypeOuverture::Voie, $hier->modify('-1 day')), 'Le désinscrit est exclu');
        $calcul->calculer(TypeOuverture::Voie, new \DateTimeImmutable('today'));

        $classement = $this->em()->getRepository(Classement::class)->findBy(['type' => TypeOuverture::Voie, 'date' => new \DateTimeImmutable('today')], ['rang' => 'ASC']);
        $this->assertSame('alice', $classement[0]->getUtilisateur()->getNomUtilisateur());
        $this->assertSame(3, $classement[0]->getTop());
        $this->assertSame('7b', $classement[0]->getCotationMax());
        $this->assertSame((int) round((50 + 70 + 72) / 10 * 23), $classement[0]->getScore());
        $this->assertTrue($classement[0]->isEnProgression(), 'Alice passe de 2e à 1re');
        $this->assertFalse($classement[1]->isEnProgression());
    }
}
