<?php

namespace App\Tests\Api;

use App\Entity\Enum\StatutUtilisateur;
use App\Tests\ApiTestCase;
use Doctrine\ORM\EntityManagerInterface;

class AuthEtProfilTest extends ApiTestCase
{
    private const EMAIL = 'a@test.fr';
    private const ROUTE_LOGIN = '/api/auth/login';
    private const ROUTE_ME = '/api/me';

    public function testLoginRenvoieUnJeton(): void
    {
        $this->creerUtilisateur(self::EMAIL, self::MOT_DE_PASSE);

        $this->requeteJson('POST', self::ROUTE_LOGIN, ['email' => self::EMAIL, 'password' => self::MOT_DE_PASSE]);

        $this->assertResponseStatusCodeSame(200);
        $this->assertNotEmpty($this->reponseJson()['token']);
    }

    public function testLoginAvecMauvaisMotDePasseRenvoie401(): void
    {
        $this->creerUtilisateur(self::EMAIL, self::MOT_DE_PASSE);

        $this->requeteJson('POST', self::ROUTE_LOGIN, ['email' => self::EMAIL, 'password' => 'faux']);

        $this->assertResponseStatusCodeSame(401);
    }

    public function testLoginCompteDesinscritRenvoie401(): void
    {
        $utilisateur = $this->creerUtilisateur(self::EMAIL, self::MOT_DE_PASSE);
        $utilisateur->setStatut(StatutUtilisateur::Desinscrit);
        static::getContainer()->get(EntityManagerInterface::class)->flush();

        $this->requeteJson('POST', self::ROUTE_LOGIN, ['email' => self::EMAIL, 'password' => self::MOT_DE_PASSE]);

        $this->assertResponseStatusCodeSame(401);
    }

    public function testJetonDUnCompteDesinscritEstRefuse(): void
    {
        $utilisateur = $this->creerUtilisateur(self::EMAIL, self::MOT_DE_PASSE);
        $jeton = $this->obtenirJeton(self::EMAIL, self::MOT_DE_PASSE);
        $utilisateur->setStatut(StatutUtilisateur::Desinscrit);
        static::getContainer()->get(EntityManagerInterface::class)->flush();

        $this->requeteJson('GET', self::ROUTE_ME, jeton: $jeton);

        $this->assertResponseStatusCodeSame(401);
    }

    public function testMeSansJetonRenvoie401(): void
    {
        $this->requeteJson('GET', self::ROUTE_ME);

        $this->assertResponseStatusCodeSame(401);
    }

    public function testMeAvecJetonFalsifieRenvoie401(): void
    {
        $this->requeteJson('GET', self::ROUTE_ME, jeton: 'eyJhbGciOiJSUzI1NiJ9.bidon.signature');

        $this->assertResponseStatusCodeSame(401);
    }

    public function testMeRenvoieLeProfilSansDonneesSensibles(): void
    {
        $this->creerUtilisateur(self::EMAIL, self::MOT_DE_PASSE);
        $jeton = $this->obtenirJeton(self::EMAIL, self::MOT_DE_PASSE);

        $this->requeteJson('GET', self::ROUTE_ME, jeton: $jeton);

        $this->assertResponseStatusCodeSame(200);
        $profil = $this->reponseJson();
        $this->assertSame(self::EMAIL, $profil['email']);
        $this->assertArrayNotHasKey('password', $profil);
        $this->assertArrayNotHasKey('roles', $profil);
    }

    public function testJetonRenouvelePermetUneNouvelleRequete(): void
    {
        $this->creerUtilisateur(self::EMAIL, self::MOT_DE_PASSE);
        $jeton = $this->obtenirJeton(self::EMAIL, self::MOT_DE_PASSE);

        $this->requeteJson('GET', self::ROUTE_ME, jeton: $jeton);
        $this->assertResponseStatusCodeSame(200);

        $nouveauJeton = $this->client->getResponse()->headers->get('X-Token');
        $this->assertIsString($nouveauJeton);
        $this->assertNotEmpty($nouveauJeton);

        $this->requeteJson('GET', self::ROUTE_ME, jeton: $nouveauJeton);
        $this->assertResponseStatusCodeSame(200);
        $this->assertSame(self::EMAIL, $this->reponseJson()['email']);
    }

    public function testSallesAccessiblesSansJeton(): void
    {
        $this->requeteJson('GET', '/api/salles');

        $this->assertResponseStatusCodeSame(200);
        $this->assertIsArray($this->reponseJson());
    }
}
