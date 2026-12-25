<?php

namespace App\Api;

use App\Api\Exception\ValidationException;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpKernel\Exception\BadRequestHttpException;

/**
 * Lecture et validation des champs d'un corps JSON.
 * Les erreurs sont cumulées puis levées ensemble par valider() (422 avec le détail par champ).
 *
 *     $champs = Champs::depuis($request);
 *     $email = $champs->texte('email', requis: true, max: 180);
 *     $champs->valider();
 */
final class Champs
{
    /** @var array<string, string> */
    private array $erreurs = [];

    /**
     * @param array<string, mixed> $donnees
     */
    public function __construct(private readonly array $donnees)
    {
    }

    public static function depuis(Request $request): self
    {
        $contenu = trim($request->getContent());
        if ($contenu === '') {
            return new self([]);
        }

        try {
            $donnees = json_decode($contenu, true, 512, JSON_THROW_ON_ERROR);
        } catch (\JsonException) {
            throw new BadRequestHttpException('Le corps de la requête doit être du JSON valide.');
        }

        if (!is_array($donnees) || array_is_list($donnees) && $donnees !== []) {
            throw new BadRequestHttpException('Le corps de la requête doit être un objet JSON.');
        }

        return new self($donnees);
    }

    public function a(string $champ): bool
    {
        return array_key_exists($champ, $this->donnees);
    }

    public function texte(string $champ, bool $requis = false, int $min = 0, int $max = 255, ?string $motif = null): ?string
    {
        $valeur = $this->donnees[$champ] ?? null;
        if ($valeur === null || $valeur === '') {
            if ($requis) {
                $this->erreurs[$champ] = 'Ce champ est obligatoire.';
            }

            return null;
        }
        if (!is_string($valeur)) {
            $this->erreurs[$champ] = 'Ce champ doit être une chaîne de caractères.';

            return null;
        }

        $valeur = trim($valeur);
        $longueur = mb_strlen($valeur);
        if ($longueur < $min || $longueur > $max) {
            $this->erreurs[$champ] = sprintf('Ce champ doit faire entre %d et %d caractères.', $min, $max);
        } elseif ($motif !== null && !preg_match($motif, $valeur)) {
            $this->erreurs[$champ] = 'Ce champ a un format invalide.';
        }

        return $valeur;
    }

    public function email(string $champ, bool $requis = false): ?string
    {
        $valeur = $this->texte($champ, $requis, max: 180);
        if ($valeur !== null && !isset($this->erreurs[$champ]) && filter_var($valeur, FILTER_VALIDATE_EMAIL) === false) {
            $this->erreurs[$champ] = 'Adresse email invalide.';
        }

        return $valeur !== null ? mb_strtolower($valeur) : null;
    }

    public function entier(string $champ, bool $requis = false, int $min = PHP_INT_MIN, int $max = PHP_INT_MAX): ?int
    {
        $valeur = $this->donnees[$champ] ?? null;
        if ($valeur === null) {
            if ($requis) {
                $this->erreurs[$champ] = 'Ce champ est obligatoire.';
            }

            return null;
        }
        if (!is_int($valeur)) {
            $this->erreurs[$champ] = 'Ce champ doit être un entier.';

            return null;
        }
        if ($valeur < $min || $valeur > $max) {
            $this->erreurs[$champ] = $max === PHP_INT_MAX
                ? sprintf('Ce champ doit être supérieur ou égal à %d.', $min)
                : sprintf('Ce champ doit être compris entre %d et %d.', $min, $max);
        }

        return $valeur;
    }

    public function booleen(string $champ, bool $defaut = false): bool
    {
        $valeur = $this->donnees[$champ] ?? null;
        if ($valeur === null) {
            return $defaut;
        }
        if (!is_bool($valeur)) {
            $this->erreurs[$champ] = 'Ce champ doit être un booléen.';

            return $defaut;
        }

        return $valeur;
    }

    public function date(string $champ, bool $requis = false): ?\DateTimeImmutable
    {
        $valeur = $this->texte($champ, $requis, max: 10);
        if ($valeur === null || isset($this->erreurs[$champ])) {
            return null;
        }

        $date = \DateTimeImmutable::createFromFormat('!Y-m-d', $valeur);
        if ($date === false || $date->format('Y-m-d') !== $valeur) {
            $this->erreurs[$champ] = 'Date invalide (format attendu : AAAA-MM-JJ).';

            return null;
        }

        return $date;
    }

    /**
     * @template T of \BackedEnum
     *
     * @param class-string<T> $enum
     *
     * @return T|null
     */
    public function choix(string $champ, string $enum, bool $requis = false): ?\BackedEnum
    {
        $valeur = $this->texte($champ, $requis, max: 50);
        if ($valeur === null || isset($this->erreurs[$champ])) {
            return null;
        }

        $cas = $enum::tryFrom($valeur);
        if ($cas === null) {
            $valeurs = array_map(fn (\BackedEnum $c) => $c->value, $enum::cases());
            $this->erreurs[$champ] = 'Valeur invalide, valeurs possibles : ' . implode(', ', $valeurs) . '.';
        }

        return $cas;
    }

    /**
     * @return list<array<string, mixed>>
     */
    public function liste(string $champ): array
    {
        $valeur = $this->donnees[$champ] ?? [];
        if (!is_array($valeur) || !array_is_list($valeur)) {
            $this->erreurs[$champ] = 'Ce champ doit être une liste.';

            return [];
        }

        return $valeur;
    }

    public function erreur(string $champ, string $message): void
    {
        $this->erreurs[$champ] ??= $message;
    }

    public function aDesErreurs(): bool
    {
        return $this->erreurs !== [];
    }

    public function valider(): void
    {
        if ($this->erreurs !== []) {
            throw new ValidationException($this->erreurs);
        }
    }
}
