<?php

namespace App\Tests;

use App\Entity\Enum\TypeOuverture;
use App\Entity\Grimpe;
use App\Entity\Ouverture;
use App\Entity\Propriete;
use App\Entity\Salle;
use App\Entity\Seance;
use App\Entity\Utilisateur;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\KernelBrowser;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;
use Symfony\Component\PasswordHasher\Hasher\UserPasswordHasherInterface;

/**
 * Base des tests de l'API : client HTTP JSON et constructeurs de données.
 * Chaque test tourne dans une transaction annulée à la fin (DAMA), la base de test reste vide.
 */
abstract class ApiTestCase extends WebTestCase
{
    protected const MOT_DE_PASSE = 'mot-de-passe-test';

    protected KernelBrowser $client;

    protected function setUp(): void
    {
        $this->client = static::createClient();
    }

    protected function em(): EntityManagerInterface
    {
        return static::getContainer()->get(EntityManagerInterface::class);
    }

    protected function creerUtilisateur(
        string $email = 'grimpeur@test.fr',
        string $motDePasse = self::MOT_DE_PASSE,
        array $roles = [],
    ): Utilisateur {
        $hasher = static::getContainer()->get(UserPasswordHasherInterface::class);

        $utilisateur = (new Utilisateur())
            ->setEmail($email)
            ->setNomUtilisateur(explode('@', $email)[0])
            ->setRoles($roles);
        $utilisateur->setPassword($hasher->hashPassword($utilisateur, $motDePasse));

        $this->em()->persist($utilisateur);
        $this->em()->flush();

        return $utilisateur;
    }

    protected function creerSalle(string $nom = 'Montaudran'): Salle
    {
        $salle = (new Salle())->setNom($nom)->setVille('Toulouse')->setPays('FR')
            ->setImage('altissimo-montaudran.jpg')->setPlan('altissimo-montaudran.svg');
        $this->em()->persist($salle);
        $this->em()->flush();

        return $salle;
    }

    protected function creerOuverture(
        Salle $salle,
        TypeOuverture $type = TypeOuverture::Voie,
        string $cotation = '6a',
        bool $enTete = true,
        ?\DateTimeImmutable $dateCreation = null,
    ): Ouverture {
        $propriete = $this->em()->getRepository(Propriete::class)->findOneBy([])
            ?? (new Propriete())->setNom('resi')->setCouleurHex('#ff0000');
        $this->em()->persist($propriete);

        $ouverture = (new Ouverture())
            ->setSalle($salle)
            ->setType($type)
            ->setCotation($cotation)
            ->setCouleur('Bleu')
            ->setPropriete($propriete)
            ->setRelais(1)
            ->setEnTete($enTete)
            ->setDateCreation($dateCreation ?? new \DateTimeImmutable('-30 days'));
        $this->em()->persist($ouverture);
        $this->em()->flush();

        return $ouverture;
    }

    protected function creerSeance(Utilisateur $utilisateur, Salle $salle, string $date = '-1 day', array $ouvertures = []): Seance
    {
        $seance = (new Seance())->setUtilisateur($utilisateur)->setSalle($salle)
            ->setDateSeance(new \DateTimeImmutable($date . ' 00:00'));
        foreach ($ouvertures as $ouverture) {
            $seance->addGrimpe((new Grimpe())->setOuverture($ouverture)->setMontee(1)->setTop(1)->setFlash(true));
        }
        $this->em()->persist($seance);
        $this->em()->flush();

        return $seance;
    }

    protected function requeteJson(string $methode, string $uri, ?array $corps = null, ?string $jeton = null): void
    {
        $serveur = ['CONTENT_TYPE' => 'application/json', 'HTTP_ACCEPT' => 'application/json'];
        if ($jeton !== null) {
            $serveur['HTTP_AUTHORIZATION'] = 'Bearer ' . $jeton;
        }

        $this->client->request(
            $methode,
            $uri,
            server: $serveur,
            content: $corps !== null ? json_encode($corps) : null,
        );
    }

    protected function obtenirJeton(string $email, string $motDePasse = self::MOT_DE_PASSE): string
    {
        $this->requeteJson('POST', '/api/auth/login', ['email' => $email, 'password' => $motDePasse]);

        return $this->reponseJson()['token'];
    }

    /**
     * Crée un grimpeur et renvoie [utilisateur, jeton].
     *
     * @return array{0: Utilisateur, 1: string}
     */
    protected function connecter(string $email = 'grimpeur@test.fr'): array
    {
        $utilisateur = $this->creerUtilisateur($email);

        return [$utilisateur, $this->obtenirJeton($email)];
    }

    protected function reponseJson(): array
    {
        return json_decode($this->client->getResponse()->getContent(), true, flags: JSON_THROW_ON_ERROR);
    }
}
