<?php

namespace App\DataFixtures;

use Faker\Factory;
use Faker\Generator;

/**
 * Données et outils partagés par les fixtures de démonstration.
 *
 * Les salles (noms, villes, images, plans) sont réelles. Les ouvertures et les contests reprennent
 * les exemples du front (data/*.json). Le reste est inventé.
 */
final class DemoData
{
    // Mot de passe de tous les comptes de démonstration
    public const MOT_DE_PASSE = 'mcl2026';

    // Graine Faker : les mêmes données à chaque chargement
    public const GRAINE = 2026;

    // Date de la dernière ouverture des données du front : elle est recalée à "aujourd'hui - 2 jours"
    private const DATE_REFERENCE = '2026-11-28';

    /**
     * Salles réelles d'Altissimo, indexées par leur identifiant dans le data.json du front.
     *
     * @var array<int, array{nom: string, ville: string, pays: string, fichier: string}>
     */
    public const SALLES = [
        1 => ['nom' => 'Montaudran', 'ville' => 'Toulouse', 'pays' => 'FR', 'fichier' => 'altissimo-montaudran'],
        2 => ['nom' => 'Grabels', 'ville' => 'Grabels', 'pays' => 'FR', 'fichier' => 'altissimo-grabels'],
        3 => ['nom' => 'Albi', 'ville' => 'Albi', 'pays' => 'FR', 'fichier' => 'altissimo-albi'],
        4 => ['nom' => 'Saint-Martin', 'ville' => 'Toulouse', 'pays' => 'FR', 'fichier' => 'altissimo-saint-martin'],
        5 => ['nom' => 'Odysseum', 'ville' => 'Montpellier', 'pays' => 'FR', 'fichier' => 'altissimo-odysseum'],
        6 => ['nom' => 'Marseille', 'ville' => 'Marseille', 'pays' => 'FR', 'fichier' => 'altissimo-marseille'],
        7 => ['nom' => 'Haut Gazon', 'ville' => 'Moulins-lès-Metz', 'pays' => 'FR', 'fichier' => 'altissimo-haut-gazon'],
        8 => ['nom' => 'Perpignan', 'ville' => 'Cabestany', 'pays' => 'FR', 'fichier' => 'altissimo-perpignan'],
        9 => ['nom' => 'Portet', 'ville' => 'Portet-sur-Garonne', 'pays' => 'FR', 'fichier' => 'altissimo-portet'],
        10 => ['nom' => 'Loisirama', 'ville' => 'Metz', 'pays' => 'FR', 'fichier' => 'altissimo-loisirama'],
        11 => ['nom' => 'Landes', 'ville' => 'Saint-Geours-de-Maremne', 'pays' => 'FR', 'fichier' => 'altissimo-landes'],
        12 => ['nom' => 'Lisboa', 'ville' => 'Lisboa', 'pays' => 'PT', 'fichier' => 'altissimo-lisboa'],
        13 => ['nom' => 'Nantes', 'ville' => 'Saint-Sébastien-sur-Loire', 'pays' => 'FR', 'fichier' => 'altissimo-nantes'],
    ];

    public static function faker(int $decalageGraine = 0): Generator
    {
        $faker = Factory::create('fr_FR');
        $faker->seed(self::GRAINE + $decalageGraine);

        return $faker;
    }

    public static function aujourdhui(): \DateTimeImmutable
    {
        return new \DateTimeImmutable('today');
    }

    /**
     * Décale une date des données du front pour que la démo reste récente quel que soit le jour du chargement.
     */
    public static function recaler(string $date): \DateTimeImmutable
    {
        $reference = new \DateTimeImmutable(self::DATE_REFERENCE);
        $cible = self::aujourdhui()->modify('-2 days');
        $jours = (int) $reference->diff($cible)->format('%r%a');

        return (new \DateTimeImmutable($date))->modify(sprintf('%+d days', $jours));
    }

    /**
     * @return list<array<string, mixed>>
     */
    public static function lireJson(string $fichier): array
    {
        $contenu = file_get_contents(__DIR__ . '/data/' . $fichier);

        return json_decode($contenu, true, flags: JSON_THROW_ON_ERROR);
    }

    public static function refSalle(int $idFront): string
    {
        return 'salle-' . $idFront;
    }

    public static function refOuverture(int $idFront): string
    {
        return 'ouverture-' . $idFront;
    }
}
