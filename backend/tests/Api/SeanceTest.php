<?php

namespace App\Tests\Api;

use App\Entity\Enum\TypeOuverture;
use App\Entity\Ouverture;
use App\Entity\Salle;
use App\Tests\ApiTestCase;

class SeanceTest extends ApiTestCase
{
    private Salle $salle;
    private Ouverture $voie;
    private Ouverture $bloc;
    private string $jeton;

    protected function setUp(): void
    {
        parent::setUp();
        $this->salle = $this->creerSalle();
        $this->voie = $this->creerOuverture($this->salle);
        $this->bloc = $this->creerOuverture($this->salle, TypeOuverture::Bloc, '5C', false);
        [, $this->jeton] = $this->connecter();
    }

    private function creer(array $corps): array
    {
        $this->requeteJson('POST', '/api/seances', $corps, $this->jeton);

        return $this->reponseJson();
    }

    public function testCreerUneSeanceAvecSesGrimpes(): void
    {
        $seance = $this->creer([
            'date' => (new \DateTimeImmutable('-1 day'))->format('Y-m-d'),
            'grimpes' => [
                ['ligne_id' => $this->voie->getId(), 'montee_tete' => 2, 'top_tete' => 1],
                ['ligne_id' => $this->bloc->getId(), 'montee' => 1, 'top' => 1, 'flash' => true],
            ],
        ]);

        $this->assertResponseStatusCodeSame(201);
        $this->assertSame($this->salle->getId(), $seance['salle_id'], 'Salle déduite des grimpes');
        $this->assertCount(2, $seance['grimpes']);
        $this->assertSame(1, $seance['grimpes'][0]['top_tete']);

        $this->requeteJson('GET', '/api/seances/' . $seance['id'], jeton: $this->jeton);
        $this->assertResponseStatusCodeSame(200);
        $this->requeteJson('GET', '/api/seances', jeton: $this->jeton);
        $this->assertCount(1, $this->reponseJson());
    }

    public function testRegleDesGrimpesRenvoient422(): void
    {
        $autreSalle = $this->creerSalle('Albi');
        $ailleurs = $this->creerOuverture($autreSalle);
        $future = $this->creerOuverture($this->salle, dateCreation: new \DateTimeImmutable('+10 days'));

        $this->creer([
            'salle_id' => $this->salle->getId(),
            'grimpes' => [
                ['ligne_id' => $this->voie->getId(), 'montee' => 1, 'top' => 3],
                ['ligne_id' => $this->bloc->getId(), 'montee_tete' => 1],
                ['ligne_id' => $ailleurs->getId()],
                ['ligne_id' => $future->getId()],
                ['ligne_id' => 999999],
            ],
        ]);

        $this->assertResponseStatusCodeSame(422);
        $details = $this->reponseJson()['details'];
        $this->assertArrayHasKey('grimpes[0].top', $details);
        $this->assertArrayHasKey('grimpes[1].montee_tete', $details);
        $this->assertArrayHasKey('grimpes[2].ligne_id', $details);
        $this->assertArrayHasKey('grimpes[3].ligne_id', $details);
        $this->assertArrayHasKey('grimpes[4].ligne_id', $details);
    }

    public function testFlashSansTopEtDateFutureRenvoient422(): void
    {
        $this->creer(['salle_id' => $this->salle->getId(), 'date' => (new \DateTimeImmutable('+1 day'))->format('Y-m-d')]);
        $this->assertArrayHasKey('date', $this->reponseJson()['details']);

        $this->creer(['grimpes' => [['ligne_id' => $this->bloc->getId(), 'montee' => 1, 'flash' => true]]]);
        $this->assertArrayHasKey('grimpes[0].flash', $this->reponseJson()['details']);
    }

    public function testUneSeuleSeanceParSalleEtParJour(): void
    {
        $this->creer(['salle_id' => $this->salle->getId()]);
        $this->assertResponseStatusCodeSame(201);

        $this->creer(['salle_id' => $this->salle->getId()]);
        $this->assertResponseStatusCodeSame(409);
    }

    public function testRemplacerLesGrimpes(): void
    {
        $seance = $this->creer(['grimpes' => [
            ['ligne_id' => $this->voie->getId(), 'montee' => 3, 'top' => 1],
            ['ligne_id' => $this->bloc->getId(), 'montee' => 1],
        ]]);

        $this->requeteJson('PUT', '/api/seances/' . $seance['id'], ['grimpes' => [
            ['ligne_id' => $this->voie->getId(), 'montee' => 1],
        ]], $this->jeton);

        $this->assertResponseStatusCodeSame(200);
        $grimpes = $this->reponseJson()['grimpes'];
        $this->assertCount(1, $grimpes);
        $this->assertSame(1, $grimpes[0]['montee']);
        $this->assertSame(0, $grimpes[0]['top'], 'Remplacement complet : top remis à zéro');
    }

    public function testAjouterModifierEtSupprimerUneGrimpe(): void
    {
        $seance = $this->creer(['salle_id' => $this->salle->getId()]);
        $url = '/api/seances/' . $seance['id'] . '/grimpes';

        $this->requeteJson('POST', $url, ['ligne_id' => $this->voie->getId(), 'montee' => 2], $this->jeton);
        $this->assertResponseStatusCodeSame(201);
        $grimpe = $this->reponseJson();

        $this->requeteJson('POST', $url, ['ligne_id' => $this->voie->getId()], $this->jeton);
        $this->assertResponseStatusCodeSame(409);

        $this->requeteJson('PATCH', '/api/grimpes/' . $grimpe['id'], ['top' => 1], $this->jeton);
        $this->assertResponseStatusCodeSame(200);
        $this->assertSame(2, $this->reponseJson()['montee'], 'Les champs absents sont conservés');
        $this->assertSame(1, $this->reponseJson()['top']);

        $this->requeteJson('GET', '/api/grimpes?ligne=' . $this->voie->getId(), jeton: $this->jeton);
        $this->assertCount(1, $this->reponseJson());

        $this->requeteJson('DELETE', '/api/grimpes/' . $grimpe['id'], jeton: $this->jeton);
        $this->assertResponseStatusCodeSame(204);
        $this->requeteJson('GET', '/api/seances/' . $seance['id'], jeton: $this->jeton);
        $this->assertSame([], $this->reponseJson()['grimpes']);
    }

    public function testLesDonneesDUnAutreUtilisateurSontInaccessibles(): void
    {
        $autre = $this->creerUtilisateur('autre@test.fr');
        $seanceAutre = $this->creerSeance($autre, $this->salle, '-1 day', [$this->voie]);
        $grimpeAutre = $seanceAutre->getGrimpes()->first();

        foreach ([
            ['GET', '/api/seances/' . $seanceAutre->getId()],
            ['PUT', '/api/seances/' . $seanceAutre->getId()],
            ['DELETE', '/api/seances/' . $seanceAutre->getId()],
            ['POST', '/api/seances/' . $seanceAutre->getId() . '/grimpes'],
            ['GET', '/api/grimpes/' . $grimpeAutre->getId()],
            ['PATCH', '/api/grimpes/' . $grimpeAutre->getId()],
            ['DELETE', '/api/grimpes/' . $grimpeAutre->getId()],
        ] as [$methode, $url]) {
            $this->requeteJson($methode, $url, [], $this->jeton);
            $this->assertResponseStatusCodeSame(404, $methode . ' ' . $url);
        }

        $this->requeteJson('GET', '/api/seances', jeton: $this->jeton);
        $this->assertSame([], $this->reponseJson());
        $this->requeteJson('GET', '/api/grimpes', jeton: $this->jeton);
        $this->assertSame([], $this->reponseJson());
    }

    public function testFiltresParDateEtSuppression(): void
    {
        $utilisateur = $this->em()->getRepository(\App\Entity\Utilisateur::class)->findOneBy(['email' => 'grimpeur@test.fr']);
        $ancienne = $this->creerSeance($utilisateur, $this->salle, '-20 days');
        $this->creerSeance($utilisateur, $this->salle, '-2 days');

        $this->requeteJson('GET', '/api/seances?from=' . (new \DateTimeImmutable('-5 days'))->format('Y-m-d'), jeton: $this->jeton);
        $this->assertCount(1, $this->reponseJson());

        $this->requeteJson('GET', '/api/seances?from=pas-une-date', jeton: $this->jeton);
        $this->assertResponseStatusCodeSame(422);

        $this->requeteJson('DELETE', '/api/seances/' . $ancienne->getId(), jeton: $this->jeton);
        $this->assertResponseStatusCodeSame(204);
        $this->requeteJson('GET', '/api/seances', jeton: $this->jeton);
        $this->assertCount(1, $this->reponseJson());
    }

    public function testSeancesSansJetonRenvoie401(): void
    {
        $this->requeteJson('GET', '/api/seances');

        $this->assertResponseStatusCodeSame(401);
    }
}
