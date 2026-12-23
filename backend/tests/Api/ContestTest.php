<?php

namespace App\Tests\Api;

use App\Entity\Classement;
use App\Entity\Contest;
use App\Entity\Enum\TypeOuverture;
use App\Entity\Ouverture;
use App\Entity\Salle;
use App\Entity\Utilisateur;
use App\Tests\ApiTestCase;

class ContestTest extends ApiTestCase
{
    private Salle $salle;
    private Ouverture $voie6b;
    private Ouverture $voie7a;
    private Utilisateur $utilisateur;
    private string $jeton;

    protected function setUp(): void
    {
        parent::setUp();
        $this->salle = $this->creerSalle();
        $this->voie6b = $this->creerOuverture($this->salle, cotation: '6b');
        $this->voie7a = $this->creerOuverture($this->salle, cotation: '7a');
        [$this->utilisateur, $this->jeton] = $this->connecter();
    }

    private function contestPermanent(array $options = []): Contest
    {
        $contest = (new Contest())
            ->setNom('Voie Confirmé')
            ->setDiscipline(TypeOuverture::Voie)
            ->setCotationMin('6a')
            ->setCotationMax('6c+')
            ->setPayant($options['payant'] ?? false)
            ->setMaxParticipants($options['max'] ?? null)
            ->setVisible($options['visible'] ?? true);
        if (isset($options['dates'])) {
            $contest->setDateDebut(new \DateTimeImmutable($options['dates'][0]))->setDateFin(new \DateTimeImmutable($options['dates'][1]));
        }
        $this->em()->persist($contest);
        $this->em()->flush();

        return $contest;
    }

    private function url(Contest $contest, string $suite = ''): string
    {
        return '/api/contests/' . $contest->getId() . $suite;
    }

    public function testListeDetailEtLignesConcernees(): void
    {
        $contest = $this->contestPermanent();
        $this->contestPermanent(['visible' => false]);

        $this->requeteJson('GET', '/api/contests');
        $this->assertResponseStatusCodeSame(200);
        $this->assertCount(1, $this->reponseJson(), 'Les contests masqués ne sont pas listés');
        $this->assertSame('permanent', $this->reponseJson()[0]['statut']);
        $this->assertSame([], $this->reponseJson()[0]['id_salles']);

        $this->requeteJson('GET', '/api/contests?statut=termine');
        $this->assertSame([], $this->reponseJson());

        $this->requeteJson('GET', $this->url($contest, '/lignes'));
        $lignes = $this->reponseJson();
        $this->assertCount(1, $lignes, 'Seule la 6b est dans la plage 6a - 6c+');
        $this->assertSame($this->voie6b->getId(), $lignes[0]['id']);
    }

    public function testParticiperPuisValiderUnTop(): void
    {
        $contest = $this->contestPermanent();

        $this->requeteJson('POST', $this->url($contest, '/participations'), ['salle_id' => $this->salle->getId()], $this->jeton);
        $this->assertResponseStatusCodeSame(201);
        $this->assertSame('valide', $this->reponseJson()['statut']);

        $this->requeteJson('POST', $this->url($contest, '/participations'), ['salle_id' => $this->salle->getId()], $this->jeton);
        $this->assertResponseStatusCodeSame(409);

        $this->requeteJson('POST', $this->url($contest, '/tops'), ['ligne_id' => $this->voie6b->getId()], $this->jeton);
        $this->assertResponseStatusCodeSame(201);
        $this->assertSame($this->salle->getId(), $this->reponseJson()['id_salle']);

        $this->requeteJson('POST', $this->url($contest, '/tops'), ['ligne_id' => $this->voie6b->getId()], $this->jeton);
        $this->assertResponseStatusCodeSame(409);

        $this->requeteJson('POST', $this->url($contest, '/tops'), ['ligne_id' => $this->voie7a->getId()], $this->jeton);
        $this->assertResponseStatusCodeSame(422, 'Ligne hors plage de cotations');

        $this->requeteJson('GET', $this->url($contest, '/tops?salle=' . $this->salle->getId()), jeton: $this->jeton);
        $this->assertCount(1, $this->reponseJson());
        $this->assertSame('grimpeur', $this->reponseJson()[0]['pseudo']);

        $this->requeteJson('DELETE', $this->url($contest, '/tops/' . $this->voie6b->getId()), jeton: $this->jeton);
        $this->assertResponseStatusCodeSame(204);
    }

    public function testTopSansInscriptionValideeRenvoie403(): void
    {
        $contest = $this->contestPermanent(['payant' => true]);

        $this->requeteJson('POST', $this->url($contest, '/tops'), ['ligne_id' => $this->voie6b->getId()], $this->jeton);
        $this->assertResponseStatusCodeSame(403);

        $this->requeteJson('POST', $this->url($contest, '/participations'), ['salle_id' => $this->salle->getId()], $this->jeton);
        $this->assertSame('en_attente', $this->reponseJson()['statut'], 'Contest payant : validation par le staff');

        $this->requeteJson('POST', $this->url($contest, '/tops'), ['ligne_id' => $this->voie6b->getId()], $this->jeton);
        $this->assertResponseStatusCodeSame(403);
    }

    public function testContestTermineOuCompletOuAutreSalle(): void
    {
        $termine = $this->contestPermanent(['dates' => ['-10 days', '-5 days']]);
        $this->requeteJson('POST', $this->url($termine, '/participations'), ['salle_id' => $this->salle->getId()], $this->jeton);
        $this->assertResponseStatusCodeSame(409);

        $complet = $this->contestPermanent(['max' => 1]);
        $this->creerUtilisateur('premier@test.fr');
        $premier = $this->obtenirJeton('premier@test.fr');
        $this->requeteJson('POST', $this->url($complet, '/participations'), ['salle_id' => $this->salle->getId()], $premier);
        $this->requeteJson('POST', $this->url($complet, '/participations'), ['salle_id' => $this->salle->getId()], $this->jeton);
        $this->assertResponseStatusCodeSame(409);

        $autreSalle = $this->creerSalle('Albi');
        $local = $this->contestPermanent()->addSalle($this->em()->find(Salle::class, $this->salle->getId()));
        $this->em()->flush();
        $this->requeteJson('POST', $this->url($local, '/participations'), ['salle_id' => $autreSalle->getId()], $this->jeton);
        $this->assertResponseStatusCodeSame(422);
    }

    public function testSeDesinscrire(): void
    {
        $contest = $this->contestPermanent();
        $this->requeteJson('POST', $this->url($contest, '/participations'), ['salle_id' => $this->salle->getId()], $this->jeton);

        $this->requeteJson('DELETE', $this->url($contest, '/participations/' . $this->salle->getId()), jeton: $this->jeton);
        $this->assertResponseStatusCodeSame(204);

        $this->requeteJson('GET', $this->url($contest, '/participations'), jeton: $this->jeton);
        $this->assertSame([], $this->reponseJson());
    }

    public function testParticipationsExigentUnJeton(): void
    {
        $contest = $this->contestPermanent();

        $this->requeteJson('GET', $this->url($contest, '/participations'));

        $this->assertResponseStatusCodeSame(401);
    }

    public function testClassementLePlusRecent(): void
    {
        foreach (['-1 day' => 3, 'today' => 1] as $date => $rang) {
            $this->em()->persist((new Classement())->setType(TypeOuverture::Voie)->setDate(new \DateTimeImmutable($date))
                ->setRang($rang)->setUtilisateur($this->utilisateur)->setSalle($this->salle)->setScore(1500)->setTop(10)
                ->setCotationMax('7a')->setEnProgression($rang === 1));
        }
        $this->em()->flush();

        $this->requeteJson('GET', '/api/classements?type=voie', jeton: $this->jeton);
        $this->assertResponseStatusCodeSame(200);
        $classement = $this->reponseJson();
        $this->assertCount(1, $classement);
        $this->assertSame(1, $classement[0]['rang']);
        $this->assertSame('grimpeur', $classement[0]['pseudo']);
        $this->assertTrue($classement[0]['en_progression']);

        $this->requeteJson('GET', '/api/classements?type=voie&date=' . (new \DateTimeImmutable('-1 day'))->format('Y-m-d'), jeton: $this->jeton);
        $this->assertSame(3, $this->reponseJson()[0]['rang']);

        $this->requeteJson('GET', '/api/classements?type=bloc', jeton: $this->jeton);
        $this->assertSame([], $this->reponseJson());

        $this->requeteJson('GET', '/api/classements', jeton: $this->jeton);
        $this->assertResponseStatusCodeSame(422);
    }
}
