<?php

namespace App\Tests\Api;

use App\Tests\ApiTestCase;

class InscriptionTest extends ApiTestCase
{
    private const ROUTE = '/api/auth/register';

    private function corps(array $surcharge = []): array
    {
        return [
            'email' => 'Nouveau@Test.fr',
            'nom_utilisateur' => 'nouveau_grimpeur',
            'password' => 'un-mot-de-passe',
            'prenom' => 'Léa',
            'genre' => 'F',
            ...$surcharge,
        ];
    }

    public function testInscriptionRenvoieUnJetonEtLeProfil(): void
    {
        $this->requeteJson('POST', self::ROUTE, $this->corps());

        $this->assertResponseStatusCodeSame(201);
        $reponse = $this->reponseJson();
        $this->assertNotEmpty($reponse['token']);
        $this->assertSame('nouveau@test.fr', $reponse['utilisateur']['email']);
        $this->assertSame('fr', $reponse['utilisateur']['langue']);

        // Le compte créé peut se connecter
        $this->requeteJson('POST', '/api/auth/login', ['email' => 'nouveau@test.fr', 'password' => 'un-mot-de-passe']);
        $this->assertResponseStatusCodeSame(200);
        $this->assertSame('nouveau_grimpeur', $this->reponseJson()['utilisateur']['nom_utilisateur']);
    }

    public function testDonneesInvalidesRenvoient422AvecLeDetail(): void
    {
        $this->requeteJson('POST', self::ROUTE, $this->corps([
            'email' => 'pas-un-email',
            'nom_utilisateur' => 'a b',
            'password' => 'court',
            'genre' => 'Z',
        ]));

        $this->assertResponseStatusCodeSame(422);
        $details = $this->reponseJson()['details'];
        $this->assertArrayHasKey('email', $details);
        $this->assertArrayHasKey('nom_utilisateur', $details);
        $this->assertArrayHasKey('password', $details);
        $this->assertArrayHasKey('genre', $details);
    }

    public function testEmailOuPseudoDejaPrisRenvoie409(): void
    {
        $this->creerUtilisateur('nouveau@test.fr');
        $this->requeteJson('POST', self::ROUTE, $this->corps());
        $this->assertResponseStatusCodeSame(409);

        $this->requeteJson('POST', self::ROUTE, $this->corps(['email' => 'autre@test.fr', 'nom_utilisateur' => 'nouveau']));
        $this->assertResponseStatusCodeSame(409);
    }

    public function testCorpsQuiNestPasDuJsonRenvoie400(): void
    {
        $this->client->request('POST', self::ROUTE, server: ['CONTENT_TYPE' => 'application/json'], content: '{pas du json');

        $this->assertResponseStatusCodeSame(400);
        $this->assertSame(400, $this->reponseJson()['code']);
    }

    public function testLeJetonEstRenouveleAChaqueReponse(): void
    {
        [, $jeton] = $this->connecter();

        $this->requeteJson('GET', '/api/me', jeton: $jeton);

        $nouveauJeton = $this->client->getResponse()->headers->get('X-Token');
        $this->assertNotEmpty($nouveauJeton);
        $this->requeteJson('GET', '/api/me', jeton: $nouveauJeton);
        $this->assertResponseStatusCodeSame(200);
    }
}
