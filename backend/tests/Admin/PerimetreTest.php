<?php

namespace App\Tests\Admin;

use App\Entity\Contest;
use App\Entity\Enum\TypeOuverture;
use App\Entity\Salle;
use App\Entity\Suivi;
use App\Entity\Utilisateur;
use App\Tests\ApiTestCase;

/**
 * Cloisonnement du back-office : le staff ne voit que ses salles, et seulement
 * les séances partagées avec elles ; la direction voit tout.
 */
class PerimetreTest extends ApiTestCase
{
    private Salle $sienne;
    private Salle $autre;
    private Utilisateur $staff;

    protected function setUp(): void
    {
        parent::setUp();

        $this->sienne = $this->creerSalle('Montaudran');
        $this->autre = $this->creerSalle('Grabels');

        $this->staff = $this->creerUtilisateur('staff@test.fr', roles: ['ROLE_STAFF']);
        $this->staff->addSalleGeree($this->sienne);
        $this->em()->flush();
    }

    private function connecterStaff(): void
    {
        $this->client->loginUser($this->staff, 'main');
    }

    public function testUnGrimpeurNAPasAccesAuBackOffice(): void
    {
        $this->client->loginUser($this->creerUtilisateur(), 'main');
        $this->client->request('GET', '/admin');

        self::assertResponseStatusCodeSame(403);
    }

    public function testLaListeDesOuverturesNeMontreQueSesSalles(): void
    {
        $this->creerOuverture($this->sienne);
        $this->creerOuverture($this->autre);
        $this->connecterStaff();

        $this->client->request('GET', '/admin/ouverture');

        self::assertResponseIsSuccessful();
        $contenu = $this->client->getResponse()->getContent();
        self::assertStringContainsString('Montaudran', $contenu);
        self::assertStringNotContainsString('Grabels', $contenu);
    }

    public function testUneOuvertureDUneAutreSalleEstInaccessibleMemeParLURL(): void
    {
        $sienne = $this->creerOuverture($this->sienne);
        $autre = $this->creerOuverture($this->autre);
        $this->connecterStaff();

        $this->client->request('GET', '/admin/ouverture/' . $sienne->getId() . '/edit');
        self::assertResponseIsSuccessful();

        $this->client->request('GET', '/admin/ouverture/' . $autre->getId());
        self::assertResponseStatusCodeSame(403);

        $this->client->request('GET', '/admin/ouverture/' . $autre->getId() . '/edit');
        self::assertResponseStatusCodeSame(403);
    }

    public function testSeulesLesSeancesPartageesSontVisibles(): void
    {
        $grimpeur = $this->creerUtilisateur('zoe.partage@test.fr');
        $autreGrimpeur = $this->creerUtilisateur('yann.prive@test.fr');
        $suivi = (new Suivi())->setUtilisateur($grimpeur)->setSalle($this->sienne);
        $this->em()->persist($suivi);
        $partagee = $this->creerSeance($grimpeur, $this->sienne);
        $nonPartagee = $this->creerSeance($autreGrimpeur, $this->sienne);
        $this->connecterStaff();

        $this->client->request('GET', '/admin/seance/' . $partagee->getId());
        self::assertResponseIsSuccessful();

        $this->client->request('GET', '/admin/seance/' . $nonPartagee->getId());
        self::assertResponseStatusCodeSame(403);

        $this->client->request('GET', '/admin/seance');
        $contenu = $this->client->getResponse()->getContent();
        self::assertStringContainsString('zoe.partage', $contenu);
        self::assertStringNotContainsString('yann.prive', $contenu);
    }

    public function testLeStaffNePeutNiCreerDeSalleNiModifierUnUtilisateur(): void
    {
        $grimpeur = $this->creerUtilisateur('lea@test.fr');
        $this->connecterStaff();

        $this->client->request('GET', '/admin/salle/new');
        self::assertResponseStatusCodeSame(403);

        $this->client->request('GET', '/admin/salle/' . $this->autre->getId() . '/edit');
        self::assertResponseStatusCodeSame(403);

        $this->client->request('GET', '/admin/utilisateur/' . $grimpeur->getId());
        self::assertResponseIsSuccessful();

        $this->client->request('GET', '/admin/utilisateur/' . $grimpeur->getId() . '/edit');
        self::assertResponseStatusCodeSame(403);
    }

    public function testUnContestCommunEstVisibleMaisPasModifiableParLeStaff(): void
    {
        $commun = (new Contest())->setNom('Contest commun')->setDiscipline(TypeOuverture::Bloc);
        $local = (new Contest())->setNom('Contest local')->setDiscipline(TypeOuverture::Bloc)->addSalle($this->sienne);
        $ailleurs = (new Contest())->setNom('Contest ailleurs')->setDiscipline(TypeOuverture::Bloc)->addSalle($this->autre);
        foreach ([$commun, $local, $ailleurs] as $contest) {
            $this->em()->persist($contest);
        }
        $this->em()->flush();
        $this->connecterStaff();

        $this->client->request('GET', '/admin/contest/' . $commun->getId());
        self::assertResponseIsSuccessful();
        $this->client->request('GET', '/admin/contest/' . $commun->getId() . '/edit');
        self::assertResponseStatusCodeSame(403);

        $this->client->request('GET', '/admin/contest/' . $local->getId() . '/edit');
        self::assertResponseIsSuccessful();

        $this->client->request('GET', '/admin/contest/' . $ailleurs->getId());
        self::assertResponseStatusCodeSame(403);
    }

    public function testLaDirectionVoitTout(): void
    {
        $autre = $this->creerOuverture($this->autre);
        $this->client->loginUser($this->creerUtilisateur('direction@test.fr', roles: ['ROLE_DIRECTION']), 'main');

        $this->client->request('GET', '/admin/ouverture/' . $autre->getId() . '/edit');
        self::assertResponseIsSuccessful();

        $this->client->request('GET', '/admin/salle/new');
        self::assertResponseIsSuccessful();
    }
}
