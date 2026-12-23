<?php

namespace App\Util;

/**
 * Comparaison de cotations françaises : 4a < 4a+ < 4b < ... < 6c+ < 7a.
 * Insensible à la casse (voies en minuscules, blocs en majuscules).
 */
final class Cotation
{
    private const MOTIF = '/^\s*([1-9])\s*([abc])?\s*(\+)?\s*$/i';

    /**
     * Valeur numérique d'une cotation pour la trier, ou null si le format est inconnu.
     * Ex. : 6a = 60, 6a+ = 61, 6b = 62, 6c+ = 65, 7a = 70.
     */
    public static function valeur(?string $cotation): ?int
    {
        if ($cotation === null || !preg_match(self::MOTIF, $cotation, $m)) {
            return null;
        }

        $degre = (int) $m[1] * 10;
        $lettre = isset($m[2]) && $m[2] !== '' ? (ord(strtolower($m[2])) - ord('a')) * 2 : 0;
        $plus = isset($m[3]) && $m[3] === '+' ? 1 : 0;

        return $degre + $lettre + $plus;
    }

    public static function estValide(?string $cotation): bool
    {
        return self::valeur($cotation) !== null;
    }

    /**
     * Comparateur pour usort : négatif si $a < $b, 0 si égales, positif si $a > $b.
     * Les cotations inconnues sont rangées à la fin.
     */
    public static function comparer(?string $a, ?string $b): int
    {
        return (self::valeur($a) ?? PHP_INT_MAX) <=> (self::valeur($b) ?? PHP_INT_MAX);
    }

    /**
     * Une borne nulle n'est pas limitante. Une cotation inconnue n'est jamais dans une plage bornée.
     */
    public static function estDansPlage(?string $cotation, ?string $min, ?string $max): bool
    {
        if ($min === null && $max === null) {
            return true;
        }

        $valeur = self::valeur($cotation);
        if ($valeur === null) {
            return false;
        }

        return ($min === null || $valeur >= self::valeur($min))
            && ($max === null || $valeur <= self::valeur($max));
    }
}
