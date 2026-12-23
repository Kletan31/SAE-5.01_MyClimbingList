<?php

namespace App\Admin;

use App\Util\Cotation;
use Doctrine\DBAL\ArrayParameterType;
use Doctrine\DBAL\Connection;

/**
 * Statistiques d'usage de l'application pour le tableau de bord (priorité du
 * CR du 2026-12-17). Tout est agrégé (aucune donnée individuelle) et filtré
 * par une liste de salles : null = toutes les salles.
 *
 * Requêtes SQL directes : les regroupements par semaine ou par jour ne sont
 * pas exprimables en DQL.
 */
class StatistiquesUsage
{
    public function __construct(private Connection $connexion)
    {
    }

    /**
     * Chiffres clés de la période, avec la valeur de la période précédente.
     *
     * @param int[]|null $salles
     *
     * @return array<string, array{valeur: int, precedent: int|null}>
     */
    public function chiffresCles(?array $salles, \DateTimeImmutable $debut, \DateTimeImmutable $fin): array
    {
        $jours = $debut->diff($fin)->days + 1;
        $debutPrecedent = $debut->modify("-{$jours} days");
        $finPrecedente = $debut->modify('-1 day');

        $mesures = [
            'grimpeurs_actifs' => fn ($d, $f) => $this->compter(
                'SELECT COUNT(DISTINCT s.utilisateur_id) FROM seance s WHERE s.date_seance BETWEEN :debut AND :fin',
                $salles, 's.salle_id', $d, $f,
            ),
            'seances' => fn ($d, $f) => $this->compter(
                'SELECT COUNT(*) FROM seance s WHERE s.date_seance BETWEEN :debut AND :fin',
                $salles, 's.salle_id', $d, $f,
            ),
            'tops' => fn ($d, $f) => $this->compter(
                'SELECT COALESCE(SUM(g.top + g.top_tete), 0) FROM grimpe g JOIN seance s ON s.id = g.seance_id WHERE s.date_seance BETWEEN :debut AND :fin',
                $salles, 's.salle_id', $d, $f,
            ),
            'nouvelles_lignes' => fn ($d, $f) => $this->compter(
                'SELECT COUNT(*) FROM ouverture o WHERE o.date_creation BETWEEN :debut AND :fin',
                $salles, 'o.salle_id', $d, $f,
            ),
        ];

        // Direction : nouveaux inscrits ; staff : nouveaux partages de séances avec ses salles
        if ($salles === null) {
            $mesures['nouveaux_inscrits'] = fn ($d, $f) => $this->compter(
                'SELECT COUNT(*) FROM utilisateur u WHERE DATE(u.date_inscription) BETWEEN :debut AND :fin',
                null, '', $d, $f,
            );
        } else {
            $mesures['nouveaux_partages'] = fn ($d, $f) => $this->compter(
                'SELECT COUNT(*) FROM suivi su WHERE DATE(su.cree_le) BETWEEN :debut AND :fin',
                $salles, 'su.salle_id', $d, $f,
            );
        }

        $resultat = [];
        foreach ($mesures as $cle => $mesure) {
            $resultat[$cle] = [
                'valeur' => $mesure($debut, $fin),
                'precedent' => $mesure($debutPrecedent, $finPrecedente),
            ];
        }

        $resultat['lignes_actives'] = [
            'valeur' => $this->compter("SELECT COUNT(*) FROM ouverture o WHERE o.statut = 'actif'", $salles, 'o.salle_id'),
            'precedent' => null,
        ];

        return $resultat;
    }

    /**
     * Séances et grimpeurs actifs par semaine (lundi), semaines vides comprises.
     *
     * @param int[]|null $salles
     *
     * @return list<array{semaine: \DateTimeImmutable, seances: int, grimpeurs: int}>
     */
    public function parSemaine(?array $salles, \DateTimeImmutable $fin, int $nbSemaines = 12): array
    {
        $lundiFin = $fin->modify('monday this week');
        $lundiDebut = $lundiFin->modify('-' . ($nbSemaines - 1) . ' weeks');

        $semaines = [];
        for ($lundi = $lundiDebut; $lundi <= $lundiFin; $lundi = $lundi->modify('+1 week')) {
            $semaines[$lundi->format('Y-m-d')] = ['semaine' => $lundi, 'seances' => 0, 'grimpeurs' => 0];
        }

        $lignes = $this->lignes(
            'SELECT DATE_SUB(s.date_seance, INTERVAL WEEKDAY(s.date_seance) DAY) AS lundi,
                    COUNT(*) AS seances, COUNT(DISTINCT s.utilisateur_id) AS grimpeurs
             FROM seance s WHERE s.date_seance BETWEEN :debut AND :fin %salles% GROUP BY lundi',
            $salles, 's.salle_id', $lundiDebut, $fin,
        );
        foreach ($lignes as $ligne) {
            if (isset($semaines[$ligne['lundi']])) {
                $semaines[$ligne['lundi']]['seances'] = (int) $ligne['seances'];
                $semaines[$ligne['lundi']]['grimpeurs'] = (int) $ligne['grimpeurs'];
            }
        }

        return array_values($semaines);
    }

    /**
     * Nombre de séances par jour de la semaine (0 = lundi).
     *
     * @param int[]|null $salles
     *
     * @return array<int, int>
     */
    public function parJourDeLaSemaine(?array $salles, \DateTimeImmutable $debut, \DateTimeImmutable $fin): array
    {
        $jours = array_fill(0, 7, 0);
        $lignes = $this->lignes(
            'SELECT WEEKDAY(s.date_seance) AS jour, COUNT(*) AS nb FROM seance s
             WHERE s.date_seance BETWEEN :debut AND :fin %salles% GROUP BY jour',
            $salles, 's.salle_id', $debut, $fin,
        );
        foreach ($lignes as $ligne) {
            $jours[(int) $ligne['jour']] = (int) $ligne['nb'];
        }

        return $jours;
    }

    /**
     * Tops par niveau (6a, 6b... sans le "+"), du plus facile au plus dur.
     *
     * @param int[]|null $salles
     *
     * @return array<string, int>
     */
    public function topsParNiveau(?array $salles, \DateTimeImmutable $debut, \DateTimeImmutable $fin): array
    {
        $lignes = $this->lignes(
            'SELECT o.cotation, SUM(g.top + g.top_tete) AS tops FROM grimpe g
             JOIN seance s ON s.id = g.seance_id JOIN ouverture o ON o.id = g.ouverture_id
             WHERE s.date_seance BETWEEN :debut AND :fin %salles% GROUP BY o.cotation',
            $salles, 's.salle_id', $debut, $fin,
        );

        $niveaux = [];
        foreach ($lignes as $ligne) {
            $niveau = rtrim(strtolower(preg_replace('/\s+/', '', $ligne['cotation'])), '+');
            if (!Cotation::estValide($niveau) || (int) $ligne['tops'] === 0) {
                continue;
            }
            $niveaux[$niveau] = ($niveaux[$niveau] ?? 0) + (int) $ligne['tops'];
        }
        uksort($niveaux, Cotation::comparer(...));

        return $niveaux;
    }

    /**
     * Séances par salle sur la période, de la plus fréquentée à la moins fréquentée.
     *
     * @param int[]|null $salles
     *
     * @return list<array{nom: string, seances: int}>
     */
    public function seancesParSalle(?array $salles, \DateTimeImmutable $debut, \DateTimeImmutable $fin): array
    {
        $lignes = $this->lignes(
            'SELECT sa.nom, COUNT(s.id) AS seances FROM salle sa
             LEFT JOIN seance s ON s.salle_id = sa.id AND s.date_seance BETWEEN :debut AND :fin
             WHERE 1 = 1 %salles% GROUP BY sa.id, sa.nom ORDER BY seances DESC, sa.nom',
            $salles, 'sa.id', $debut, $fin,
        );

        return array_map(static fn (array $l) => ['nom' => $l['nom'], 'seances' => (int) $l['seances']], $lignes);
    }

    /**
     * Lignes les plus réussies sur la période.
     *
     * @param int[]|null $salles
     *
     * @return list<array<string, mixed>>
     */
    public function lignesPopulaires(?array $salles, \DateTimeImmutable $debut, \DateTimeImmutable $fin, int $limite = 5): array
    {
        return $this->lignes(
            'SELECT o.id, o.type, o.cotation, o.couleur, o.couleur_hex, o.secteur, o.relais, sa.nom AS salle,
                    SUM(g.top + g.top_tete) AS tops, COUNT(DISTINCT s.utilisateur_id) AS grimpeurs
             FROM grimpe g JOIN seance s ON s.id = g.seance_id
             JOIN ouverture o ON o.id = g.ouverture_id JOIN salle sa ON sa.id = o.salle_id
             WHERE s.date_seance BETWEEN :debut AND :fin %salles%
             GROUP BY o.id, o.type, o.cotation, o.couleur, o.couleur_hex, o.secteur, o.relais, sa.nom
             ORDER BY tops DESC, grimpeurs DESC, o.id LIMIT ' . $limite,
            $salles, 's.salle_id', $debut, $fin,
        );
    }

    /**
     * Lignes actives ouvertes depuis plus de 30 jours et les moins grimpées
     * sur la période : candidates au démontage.
     *
     * @param int[]|null $salles
     *
     * @return list<array<string, mixed>>
     */
    public function lignesARenouveler(?array $salles, \DateTimeImmutable $debut, \DateTimeImmutable $fin, int $limite = 5): array
    {
        return $this->lignes(
            "SELECT o.id, o.type, o.cotation, o.couleur, o.couleur_hex, o.secteur, o.relais, o.date_creation,
                    sa.nom AS salle, COUNT(s.id) AS passages
             FROM ouverture o JOIN salle sa ON sa.id = o.salle_id
             LEFT JOIN grimpe g ON g.ouverture_id = o.id
             LEFT JOIN seance s ON s.id = g.seance_id AND s.date_seance BETWEEN :debut AND :fin
             WHERE o.statut = 'actif' AND o.date_creation <= :seuil %salles%
             GROUP BY o.id, o.type, o.cotation, o.couleur, o.couleur_hex, o.secteur, o.relais, o.date_creation, sa.nom
             ORDER BY passages ASC, o.date_creation ASC, o.id LIMIT " . $limite,
            $salles, 'o.salle_id', $debut, $fin, ['seuil' => $fin->modify('-30 days')->format('Y-m-d')],
        );
    }

    /**
     * @param int[]|null $salles
     */
    private function compter(string $sql, ?array $salles, string $colonneSalle, ?\DateTimeImmutable $debut = null, ?\DateTimeImmutable $fin = null): int
    {
        [$sql, $parametres, $types] = $this->preparer($sql . ' %salles%', $salles, $colonneSalle, $debut, $fin);

        return (int) $this->connexion->fetchOne($sql, $parametres, $types);
    }

    /**
     * @param int[]|null           $salles
     * @param array<string, mixed> $autres
     *
     * @return list<array<string, mixed>>
     */
    private function lignes(string $sql, ?array $salles, string $colonneSalle, \DateTimeImmutable $debut, \DateTimeImmutable $fin, array $autres = []): array
    {
        [$sql, $parametres, $types] = $this->preparer($sql, $salles, $colonneSalle, $debut, $fin);

        return $this->connexion->fetchAllAssociative($sql, $parametres + $autres, $types);
    }

    /**
     * Remplace %salles% par le filtre de salles et prépare les paramètres.
     *
     * @param int[]|null $salles
     *
     * @return array{string, array<string, mixed>, array<string, mixed>}
     */
    private function preparer(string $sql, ?array $salles, string $colonneSalle, ?\DateTimeImmutable $debut, ?\DateTimeImmutable $fin): array
    {
        $parametres = [];
        $types = [];

        if ($debut !== null && $fin !== null) {
            $parametres['debut'] = $debut->format('Y-m-d');
            $parametres['fin'] = $fin->format('Y-m-d');
        }

        $filtre = '';
        if ($salles !== null) {
            $filtre = "AND {$colonneSalle} IN (:salles)";
            $parametres['salles'] = $salles === [] ? [0] : $salles;
            $types['salles'] = ArrayParameterType::INTEGER;
        }

        return [str_replace('%salles%', $filtre, $sql), $parametres, $types];
    }
}
