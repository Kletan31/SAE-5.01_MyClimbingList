<?php

namespace App\Tests\Api;

use App\Entity\Enum\StatutUtilisateur;
use App\Tests\ApiTestCase;
use Doctrine\ORM\EntityManagerInterface;
use Lexik\Bundle\JWTAuthenticationBundle\Services\JWTTokenManagerInterface;

class AuthEtProfilTest extends ApiTestCase
{
    private const EMAIL = 'a@test.fr';
    private const ENTETE_JETON = 'X-Token';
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

    public function testJetonExpireRenvoie401SansNouveauJeton(): void
    {
        $utilisateur = $this->creerUtilisateur(self::EMAIL, self::MOT_DE_PASSE);
        $jetonExpire = static::getContainer()->get(JWTTokenManagerInterface::class)
            ->createFromPayload($utilisateur, ['exp' => time() - 60]);

        $this->requeteJson('GET', self::ROUTE_ME, jeton: $jetonExpire);

        $this->assertResponseStatusCodeSame(401);
        $this->assertFalse($this->client->getResponse()->headers->has(self::ENTETE_JETON));
    }

    public function testCompteDesinscritNeRecoitPasDeNouveauJeton(): void
    {
        $utilisateur = $this->creerUtilisateur(self::EMAIL, self::MOT_DE_PASSE);
        $jeton = $this->obtenirJeton(self::EMAIL, self::MOT_DE_PASSE);
        $utilisateur->setStatut(StatutUtilisateur::Desinscrit);
        $this->em()->flush();

        $this->requeteJson('GET', self::ROUTE_ME, jeton: $jeton);

        $this->assertResponseStatusCodeSame(401);
        $this->assertFalse($this->client->getResponse()->headers->has(self::ENTETE_JETON));
    }

    public function testRouteApiSansJetonNeRenvoiePasDeNouveauJeton(): void
    {
        $this->requeteJson('GET', '/api/salles');

        $this->assertResponseStatusCodeSame(200);
        $this->assertFalse($this->client->getResponse()->headers->has(self::ENTETE_JETON));
    }

    public function testNouveauJetonRenvoyeAussiSurUneReponseDErreur(): void
    {
        $this->creerUtilisateur(self::EMAIL, self::MOT_DE_PASSE);
        $jeton = $this->obtenirJeton(self::EMAIL, self::MOT_DE_PASSE);

        $this->requeteJson('GET', '/api/seances/999999', jeton: $jeton);

        $this->assertResponseStatusCodeSame(404);
        $this->assertNotEmpty($this->client->getResponse()->headers->get(self::ENTETE_JETON));
    }

    public function testEnteteDuNouveauJetonEstExposeAuClient(): void
    {
        $this->creerUtilisateur(self::EMAIL, self::MOT_DE_PASSE);
        $jeton = $this->obtenirJeton(self::EMAIL, self::MOT_DE_PASSE);

        $this->requeteJson('GET', self::ROUTE_ME, jeton: $jeton);

        $this->assertResponseHeaderSame('Access-Control-Expose-Headers', self::ENTETE_JETON);
    }

    public function testSallesAccessiblesSansJeton(): void
    {
        $this->requeteJson('GET', '/api/salles');

        $this->assertResponseStatusCodeSame(200);
        $this->assertIsArray($this->reponseJson());
    }
}
