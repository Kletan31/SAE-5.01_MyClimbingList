<?php

namespace App\Tests\Admin;

use App\Admin\StatistiquesUsage;
use App\Entity\Suivi;
use App\Tests\ApiTestCase;

class TableauDeBordTest extends ApiTestCase
{
    public function testLesStatistiquesSontFiltreesParSalle(): void
    {
        $montaudran = $this->creerSalle('Montaudran');
        $grabels = $this->creerSalle('Grabels');
        $lea = $this->creerUtilisateur('lea@test.fr');
        $max = $this->creerUtilisateur('max@test.fr');

        $voie = $this->creerOuverture($montaudran, cotation: '6a+');
        $bloc = $this->creerOuverture($grabels, cotation: '5c');
        $this->creerSeance($lea, $montaudran, '-1 day', [$voie]);
        $this->creerSeance($max, $montaudran, '-2 days', [$voie]);
        $this->creerSeance($lea, $grabels, '-3 days', [$bloc]);
        $this->creerSeance($lea, $grabels, '-40 days', [$bloc]); // hors période

        $stats = static::getContainer()->get(StatistiquesUsage::class);
        $fin = new \DateTimeImmutable('today');
        $debut = $fin->modify('-29 days');

        $tout = $stats->chiffresCles(null, $debut, $fin);
        self::assertSame(2, $tout['grimpeurs_actifs']['valeur']);
        self::assertSame(3, $tout['seances']['valeur']);
        self::assertSame(3, $tout['tops']['valeur']);
        self::assertSame(1, $tout['seances']['precedent']);
        self::assertArrayHasKey('nouveaux_inscrits', $tout);

        $local = $stats->chiffresCles([$montaudran->getId()], $debut, $fin);
        self::assertSame(2, $local['seances']['valeur']);
        self::assertSame(0, $local['seances']['precedent']);
        self::assertArrayHasKey('nouveaux_partages', $local);
        self::assertArrayNotHasKey('nouveaux_inscrits', $local);

        // Le "+" est regroupé avec son niveau, du plus facile au plus dur
        self::assertSame(['5c' => 1, '6a' => 2], $stats->topsParNiveau(null, $debut, $fin));

        $semaines = $stats->parSemaine(null, $fin);
        self::assertCount(12, $semaines);
        self::assertSame(4, array_sum(array_column($semaines, 'seances')));

        self::assertSame(3, array_sum($stats->parJourDeLaSemaine(null, $debut, $fin)));
        self::assertSame('Montaudran', $stats->seancesParSalle(null, $debut, $fin)[0]['nom']);
        self::assertSame($voie->getId(), (int) $stats->lignesPopulaires(null, $debut, $fin)[0]['id']);
    }

    public function testLaDirectionVoitLeTableauDeBordDeToutesLesSalles(): void
    {
        $this->creerSalle('Montaudran');
        $this->creerSalle('Grabels');
        $this->client->loginUser($this->creerUtilisateur('direction@test.fr', roles: ['ROLE_DIRECTION']), 'main');

        $this->client->request('GET', '/admin?periode=7');

        self::assertResponseIsSuccessful();
        self::assertSelectorTextContains('.mcl-perimetre', 'Toutes les salles');
        self::assertSelectorExists('select#salle option:contains("Grabels")');
        self::assertSelectorTextContains('.mcl-tuiles', 'Nouveaux inscrits');
    }

    public function testLeStaffNePeutPasChoisirUneSalleHorsDeSonPerimetre(): void
    {
        $sienne = $this->creerSalle('Montaudran');
        $autre = $this->creerSalle('Grabels');
        $staff = $this->creerUtilisateur('staff@test.fr', roles: ['ROLE_STAFF']);
        $staff->addSalleGeree($sienne);
        $this->em()->persist((new Suivi())->setUtilisateur($this->creerUtilisateur())->setSalle($sienne));
        $this->em()->flush();
        $this->client->loginUser($staff, 'main');

        $this->client->request('GET', '/admin?salle=' . $autre->getId());

        self::assertResponseIsSuccessful();
        self::assertSelectorTextContains('.mcl-perimetre', 'Montaudran');
        self::assertSelectorTextNotContains('.mcl-perimetre', 'Grabels');
        self::assertSelectorTextContains('.mcl-tuiles', 'Nouveaux partages');
    }
}
