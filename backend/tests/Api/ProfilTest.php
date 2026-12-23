<?php

namespace App\Tests\Api;

use App\Entity\Enum\TypeOuverture;
use App\Tests\ApiTestCase;

class ProfilTest extends ApiTestCase
{
    public function testModifierLeProfil(): void
    {
        [, $jeton] = $this->connecter();

        $this->requeteJson('PATCH', '/api/me', ['prenom' => 'Tom', 'langue' => 'en', 'nom_utilisateur' => 'tom_31'], $jeton);

        $this->assertResponseStatusCodeSame(200);
        $profil = $this->reponseJson();
        $this->assertSame('Tom', $profil['prenom']);
        $this->assertSame('en', $profil['langue']);
        $this->assertSame('tom_31', $profil['nom_utilisateur']);
    }

    public function testPseudoDejaPrisRenvoie409(): void
    {
        $this->creerUtilisateur('pris@test.fr');
        [, $jeton] = $this->connecter();

        $this->requeteJson('PATCH', '/api/me', ['nom_utilisateur' => 'pris'], $jeton);

        $this->assertResponseStatusCodeSame(409);
    }

    public function testChangerDeMotDePasseExigeLAncien(): void
    {
        [, $jeton] = $this->connecter();

        $this->requeteJson('PATCH', '/api/me', ['mot_de_passe_actuel' => 'faux', 'nouveau_mot_de_passe' => 'nouveau-mdp-123'], $jeton);
        $this->assertResponseStatusCodeSame(422);

        $this->requeteJson('PATCH', '/api/me', ['mot_de_passe_actuel' => self::MOT_DE_PASSE, 'nouveau_mot_de_passe' => 'nouveau-mdp-123'], $jeton);
        $this->assertResponseStatusCodeSame(200);

        $this->requeteJson('POST', '/api/auth/login', ['email' => 'grimpeur@test.fr', 'password' => 'nouveau-mdp-123']);
        $this->assertResponseStatusCodeSame(200);
    }

    public function testSeDesinscrireDesactiveLeCompte(): void
    {
        [, $jeton] = $this->connecter();

        $this->requeteJson('DELETE', '/api/me', jeton: $jeton);
        $this->assertResponseStatusCodeSame(204);

        $this->requeteJson('POST', '/api/auth/login', ['email' => 'grimpeur@test.fr', 'password' => self::MOT_DE_PASSE]);
        $this->assertResponseStatusCodeSame(401);
    }

    public function testSalleFavorite(): void
    {
        [, $jeton] = $this->connecter();
        $salle = $this->creerSalle();

        $this->requeteJson('PUT', '/api/salles/' . $salle->getId() . '/favorite', jeton: $jeton);
        $this->assertResponseStatusCodeSame(204);
        $this->requeteJson('GET', '/api/me', jeton: $jeton);
        $this->assertSame($salle->getId(), $this->reponseJson()['salle_favorite_id']);

        $this->requeteJson('DELETE', '/api/salles/' . $salle->getId() . '/favorite', jeton: $jeton);
        $this->requeteJson('GET', '/api/me', jeton: $jeton);
        $this->assertNull($this->reponseJson()['salle_favorite_id']);
    }

    public function testFavoriteDUneSalleInexistanteRenvoie404(): void
    {
        [, $jeton] = $this->connecter();

        $this->requeteJson('PUT', '/api/salles/999999/favorite', jeton: $jeton);

        $this->assertResponseStatusCodeSame(404);
        $this->assertSame(404, $this->reponseJson()['code']);
    }

    public function testSuivis(): void
    {
        [, $jeton] = $this->connecter();
        $salle = $this->creerSalle();

        $this->requeteJson('PUT', '/api/salles/' . $salle->getId() . '/suivi', jeton: $jeton);
        $this->requeteJson('PUT', '/api/salles/' . $salle->getId() . '/suivi', jeton: $jeton);
        $this->assertResponseStatusCodeSame(204);

        $this->requeteJson('GET', '/api/me/suivis', jeton: $jeton);
        $this->assertCount(1, $this->reponseJson());
        $this->assertSame($salle->getId(), $this->reponseJson()[0]['id_salle']);

        $this->requeteJson('DELETE', '/api/salles/' . $salle->getId() . '/suivi', jeton: $jeton);
        $this->requeteJson('GET', '/api/me/suivis', jeton: $jeton);
        $this->assertSame([], $this->reponseJson());
    }

    public function testProgressionsEtCarnet(): void
    {
        [$utilisateur, $jeton] = $this->connecter();
        $salle = $this->creerSalle();
        $voie = $this->creerOuverture($salle);
        $this->creerOuverture($salle);
        $this->creerOuverture($salle, TypeOuverture::Bloc, '5C', false);
        $this->creerSeance($utilisateur, $salle, '-2 days', [$voie]);
        $this->creerSeance($utilisateur, $salle, '-1 day', [$voie]);

        $this->requeteJson('GET', '/api/me/progressions', jeton: $jeton);
        $this->assertResponseStatusCodeSame(200);
        $progression = $this->reponseJson()[0];
        $this->assertSame($salle->getId(), $progression['salle_id']);
        $this->assertSame(['reussies' => 1, 'total' => 2], $progression['voie']);
        $this->assertSame(['reussies' => 0, 'total' => 1], $progression['bloc']);

        $this->requeteJson('GET', '/api/me/lignes', jeton: $jeton);
        $carnet = $this->reponseJson();
        $this->assertCount(1, $carnet);
        $this->assertSame($voie->getId(), $carnet[0]['ligne']['id']);
        $this->assertSame(2, $carnet[0]['nb_seances']);
        $this->assertSame(2, $carnet[0]['tops']);
        $this->assertTrue($carnet[0]['reussie']);
    }

    public function testLeCarnetNeContientQueSesPropresGrimpes(): void
    {
        $autre = $this->creerUtilisateur('autre@test.fr');
        $salle = $this->creerSalle();
        $this->creerSeance($autre, $salle, '-1 day', [$this->creerOuverture($salle)]);
        [, $jeton] = $this->connecter();

        $this->requeteJson('GET', '/api/me/lignes', jeton: $jeton);

        $this->assertSame([], $this->reponseJson());
    }
}
