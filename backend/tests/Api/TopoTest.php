<?php

namespace App\Tests\Api;

use App\Entity\Enum\StatutOuverture;
use App\Entity\Enum\TypeOuverture;
use App\Tests\ApiTestCase;

class TopoTest extends ApiTestCase
{
    public function testListeEtDetailDesSallesSansJeton(): void
    {
        $salle = $this->creerSalle();

        $this->requeteJson('GET', '/api/salles');
        $this->assertResponseStatusCodeSame(200);
        $this->assertSame('Montaudran', $this->reponseJson()[0]['nom']);

        $this->requeteJson('GET', '/api/salles/' . $salle->getId());
        $detail = $this->reponseJson();
        $this->assertSame('Toulouse', $detail['ville']);
        $this->assertStringEndsWith('/uploads/salles/altissimo-montaudran.jpg', $detail['image']);
        $this->assertStringEndsWith('/uploads/plans/altissimo-montaudran.svg', $detail['plan']);
    }

    public function testPlanDeLaSalle(): void
    {
        $salle = $this->creerSalle();

        $this->client->request('GET', '/api/salles/' . $salle->getId() . '/plan');

        $this->assertResponseStatusCodeSame(200);
        $this->assertResponseHeaderSame('Content-Type', 'image/svg+xml');
    }

    public function testPlanAbsentRenvoie404(): void
    {
        $salle = $this->creerSalle()->setPlan(null);
        $this->em()->flush();

        $this->requeteJson('GET', '/api/salles/' . $salle->getId() . '/plan');

        $this->assertResponseStatusCodeSame(404);
    }

    public function testLignesFiltreesEtDemonteesExcluesParDefaut(): void
    {
        $salle = $this->creerSalle();
        $autreSalle = $this->creerSalle('Albi');
        $voie = $this->creerOuverture($salle);
        $this->creerOuverture($salle, TypeOuverture::Bloc, '6A', false);
        $this->creerOuverture($autreSalle);
        $demontee = $this->creerOuverture($salle)->setStatut(StatutOuverture::Demonte);
        $this->em()->flush();

        $this->requeteJson('GET', '/api/lignes?salle=' . $salle->getId() . '&type=voie');
        $lignes = $this->reponseJson();
        $this->assertCount(1, $lignes);
        $this->assertSame($voie->getId(), $lignes[0]['id']);
        $this->assertSame('resi', $lignes[0]['propriete']['nom']);

        $this->requeteJson('GET', '/api/lignes?salle=' . $salle->getId() . '&statut=demonte');
        $this->assertSame($demontee->getId(), $this->reponseJson()[0]['id']);
        $this->assertNotNull($this->reponseJson()[0]['date_demontage']);

        $this->requeteJson('GET', '/api/lignes?salle=' . $salle->getId() . '&statut=tous');
        $this->assertCount(3, $this->reponseJson());
    }

    public function testFiltreInvalideRenvoie422(): void
    {
        $this->requeteJson('GET', '/api/lignes?type=escalier');

        $this->assertResponseStatusCodeSame(422);
        $this->assertArrayHasKey('type', $this->reponseJson()['details']);
    }

    public function testNouvelleLigneEtCotationMasquee(): void
    {
        $salle = $this->creerSalle()->setMasquerCotationsRecentes(true);
        $nouvelle = $this->creerOuverture($salle, dateCreation: new \DateTimeImmutable('-2 days'));
        $ancienne = $this->creerOuverture($salle, dateCreation: new \DateTimeImmutable('-20 days'));

        $this->requeteJson('GET', '/api/lignes/' . $nouvelle->getId());
        $this->assertTrue($this->reponseJson()['nouvelle']);
        $this->assertNull($this->reponseJson()['cotation']);

        $this->requeteJson('GET', '/api/lignes/' . $ancienne->getId());
        $this->assertFalse($this->reponseJson()['nouvelle']);
        $this->assertSame('6a', $this->reponseJson()['cotation']);
    }

    public function testProprietes(): void
    {
        $this->creerOuverture($this->creerSalle());

        $this->requeteJson('GET', '/api/proprietes');

        $this->assertSame([['id' => $this->reponseJson()[0]['id'], 'nom' => 'resi', 'couleur_hex' => '#ff0000']], $this->reponseJson());
    }
}
