<?php

namespace App\Tests\Admin;

use App\Tests\ApiTestCase;

class LangueTest extends ApiTestCase
{
    public function testLaLangueChoisieEstGardeePourLesPagesSuivantes(): void
    {
        $this->client->loginUser($this->creerUtilisateur('direction@test.fr', roles: ['ROLE_DIRECTION']), 'main');

        $this->client->request('GET', '/admin');
        self::assertSelectorTextContains('h1', 'Tableau de bord');

        $this->client->request('GET', '/admin?_locale=en');
        self::assertSelectorTextContains('h1', 'Dashboard');

        $this->client->request('GET', '/admin/ouverture');
        self::assertSelectorTextContains('h1', 'Routes');
    }

    public function testUneLangueInconnueEstIgnoree(): void
    {
        $this->client->loginUser($this->creerUtilisateur('direction@test.fr', roles: ['ROLE_DIRECTION']), 'main');

        $this->client->request('GET', '/admin?_locale=de');

        self::assertSelectorTextContains('h1', 'Tableau de bord');
    }

    public function testALaConnexionOnPrendLaLangueDuProfil(): void
    {
        $directrice = $this->creerUtilisateur('direction@test.fr', roles: ['ROLE_DIRECTION']);
        $directrice->setLangue('es');
        $this->em()->flush();

        $formulaire = $this->client->request('GET', '/login')->filter('form')->form([
            '_username' => 'direction@test.fr',
            '_password' => self::MOT_DE_PASSE,
        ]);
        // CSRF sans état : Symfony vérifie l'origine de la requête
        $this->client->submit($formulaire, [], ['HTTP_ORIGIN' => 'http://localhost']);
        $this->client->followRedirect();

        self::assertSelectorTextContains('h1', 'Panel');
    }
}
