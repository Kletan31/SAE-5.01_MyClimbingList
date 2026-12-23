<?php

namespace App\Controller\Api;

use App\Api\Champs;
use App\Api\Presenter;
use App\Entity\Utilisateur;
use App\Repository\UtilisateurRepository;
use Doctrine\ORM\EntityManagerInterface;
use Lexik\Bundle\JWTAuthenticationBundle\Services\JWTTokenManagerInterface;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\PasswordHasher\Hasher\UserPasswordHasherInterface;
use Symfony\Component\Routing\Attribute\Route;

/**
 * Inscription. La connexion (POST /api/auth/login) est gérée par le firewall "api_login".
 */
#[Route('/api/auth')]
class AuthController extends AbstractController
{
    public const MOTIF_PSEUDO = '/^[A-Za-z0-9_.-]+$/';
    public const GENRES = ['M', 'F', 'X'];
    public const LANGUES = ['fr', 'en', 'es', 'pt'];

    #[Route('/register', name: 'api_register', methods: ['POST'])]
    public function register(
        Request $request,
        UtilisateurRepository $utilisateurs,
        UserPasswordHasherInterface $hasher,
        JWTTokenManagerInterface $jwt,
        EntityManagerInterface $em,
        Presenter $presenter,
    ): JsonResponse {
        $champs = Champs::depuis($request);
        $email = $champs->email('email', requis: true);
        $pseudo = $champs->texte('nom_utilisateur', requis: true, min: 3, max: 50, motif: self::MOTIF_PSEUDO);
        $motDePasse = $champs->texte('password', requis: true, min: 8, max: 4096);
        $nom = $champs->texte('nom', max: 100);
        $prenom = $champs->texte('prenom', max: 100);
        $genre = self::genre($champs);
        $langue = self::langue($champs) ?? 'fr';
        $champs->valider();

        if ($utilisateurs->findOneBy(['email' => $email]) !== null) {
            throw new ConflictHttpException('Un compte existe déjà avec cette adresse email.');
        }
        if ($utilisateurs->findOneBy(['nomUtilisateur' => $pseudo]) !== null) {
            throw new ConflictHttpException("Ce nom d'utilisateur est déjà pris.");
        }

        $utilisateur = (new Utilisateur())
            ->setEmail($email)
            ->setNomUtilisateur($pseudo)
            ->setNom($nom)
            ->setPrenom($prenom)
            ->setGenre($genre)
            ->setLangue($langue);
        $utilisateur->setPassword($hasher->hashPassword($utilisateur, $motDePasse));

        $em->persist($utilisateur);
        $em->flush();

        return $this->json([
            'token' => $jwt->create($utilisateur),
            'utilisateur' => $presenter->utilisateur($utilisateur),
        ], 201);
    }

    public static function genre(Champs $champs): ?string
    {
        $genre = $champs->texte('genre', max: 1);
        if ($genre !== null && !in_array($genre, self::GENRES, true)) {
            $champs->erreur('genre', 'Valeurs possibles : ' . implode(', ', self::GENRES) . '.');
        }

        return $genre;
    }

    public static function langue(Champs $champs): ?string
    {
        $langue = $champs->texte('langue', max: 5);
        if ($langue !== null && !in_array($langue, self::LANGUES, true)) {
            $champs->erreur('langue', 'Valeurs possibles : ' . implode(', ', self::LANGUES) . '.');
        }

        return $langue;
    }
}
