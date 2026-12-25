<?php

namespace App\Api;

use App\Api\Exception\ValidationException;
use App\Entity\Grimpe;
use App\Entity\Ouverture;
use App\Entity\Salle;
use App\Entity\Seance;
use App\Entity\Utilisateur;
use App\Repository\OuvertureRepository;
use App\Repository\SalleRepository;
use App\Repository\SeanceRepository;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;

/**
 * Création et modification des séances et de leurs grimpes, avec les règles métier :
 * - une seule séance par utilisateur, salle et jour, et pas dans le futur ;
 * - une ligne grimpée appartient à la salle de la séance et était montée ce jour-là ;
 * - top <= montées, flash => au moins un top, champs "tête" seulement pour une ligne faisable en tête.
 */
final class SeanceEditeur
{
    private const MAX_MONTEES = 1000;

    public function __construct(
        private SalleRepository $salles,
        private OuvertureRepository $ouvertures,
        private SeanceRepository $seances,
    ) {
    }

    /**
     * Remplit une séance (nouvelle ou existante) à partir du corps JSON.
     * Si "grimpes" est fourni, il remplace toutes les grimpes de la séance.
     */
    public function remplir(Seance $seance, Utilisateur $utilisateur, Champs $champs): void
    {
        $estNouvelle = $seance->getId() === null;
        $seance->setUtilisateur($utilisateur);
        $grimpes = $champs->a('grimpes') ? $champs->liste('grimpes') : null;

        $this->appliquerDate($seance, $champs);
        $this->appliquerSalle($seance, $champs, $grimpes ?? []);
        $champs->valider();

        if ($grimpes !== null) {
            $this->remplacerGrimpes($seance, $grimpes);
        } elseif (!$estNouvelle) {
            $this->verifierGrimpesExistantes($seance);
        }

        $this->verifierUnicite($seance);
    }

    /**
     * Applique un corps JSON à une grimpe. Les champs absents gardent leur valeur actuelle.
     *
     * @return array<string, string> erreurs, préfixées
     */
    public function appliquer(Grimpe $grimpe, Champs $champs, string $prefixe = ''): array
    {
        if ($champs->a('ligne_id') || $grimpe->getOuverture() === null) {
            $this->appliquerLigne($grimpe, $champs);
        }
        $this->appliquerCompteurs($grimpe, $champs);
        $this->verifierCoherence($grimpe, $champs);

        try {
            $champs->valider();
        } catch (ValidationException $e) {
            $erreurs = [];
            foreach ($e->getErreurs() as $champ => $message) {
                $erreurs[$prefixe . $champ] = $message;
            }

            return $erreurs;
        }

        return [];
    }

    private function appliquerDate(Seance $seance, Champs $champs): void
    {
        $date = $champs->date('date');
        if ($date !== null) {
            $seance->setDateSeance($date);
        }
        if ($seance->getDateSeance() > new \DateTimeImmutable('today')) {
            $champs->erreur('date', 'La date ne peut pas être dans le futur.');
        }
    }

    /**
     * @param list<mixed> $grimpes
     */
    private function appliquerSalle(Seance $seance, Champs $champs, array $grimpes): void
    {
        $salleId = $champs->entier('salle_id');
        if ($salleId === null && $seance->getSalle() !== null) {
            return;
        }

        // Sans salle_id, la salle est déduite de la première ligne grimpée
        $salle = $salleId !== null ? $this->salles->find($salleId) : $this->salleDeLaPremiereLigne($grimpes);
        if ($salle === null) {
            $champs->erreur('salle_id', $salleId !== null ? 'Salle introuvable.' : 'Ce champ est obligatoire (ou indiquer des grimpes).');

            return;
        }
        $seance->setSalle($salle);
    }

    /**
     * @param list<mixed> $grimpes
     */
    private function remplacerGrimpes(Seance $seance, array $grimpes): void
    {
        // Les grimpes existantes sur une même ligne sont réutilisées : Doctrine insère avant de supprimer,
        // recréer la grimpe violerait l'unicité (séance, ligne)
        $existantes = [];
        foreach ($seance->getGrimpes() as $ancienne) {
            $existantes[$ancienne->getOuverture()?->getId()] = $ancienne;
        }

        $erreurs = [];
        $lignesVues = [];
        foreach ($grimpes as $index => $donnees) {
            $prefixe = sprintf('grimpes[%d].', $index);
            if (!is_array($donnees)) {
                $erreurs[$prefixe . 'ligne_id'] = 'Chaque grimpe doit être un objet.';
                continue;
            }

            $grimpe = $this->grimpePour($seance, $donnees, $existantes, $lignesVues);
            $erreurs += $this->appliquer($grimpe, new Champs($donnees), $prefixe);

            $ligneId = $grimpe->getOuverture()?->getId();
            if ($ligneId !== null && isset($lignesVues[$ligneId])) {
                $erreurs[$prefixe . 'ligne_id'] = 'Cette ligne apparaît plusieurs fois dans la séance.';
            }
            $lignesVues[$ligneId] = $grimpe;
        }

        if ($erreurs !== []) {
            throw new ValidationException($erreurs);
        }

        foreach ($existantes as $ancienne) {
            if (!in_array($ancienne, $lignesVues, true)) {
                $seance->removeGrimpe($ancienne);
            }
        }
    }

    /**
     * Grimpe existante sur la même ligne (remise à zéro) ou nouvelle grimpe.
     *
     * @param array<string, mixed> $donnees
     * @param array<int|string, Grimpe> $existantes
     * @param array<int|string, Grimpe> $lignesVues
     */
    private function grimpePour(Seance $seance, array $donnees, array $existantes, array $lignesVues): Grimpe
    {
        $ligneId = is_int($donnees['ligne_id'] ?? null) ? $donnees['ligne_id'] : null;
        $existante = $existantes[$ligneId] ?? null;

        if ($existante !== null && !isset($lignesVues[$ligneId])) {
            // Remplacement complet : les champs absents repartent de zéro
            return $existante->setMontee(0)->setTop(0)->setFlash(false)->setMonteeTete(0)->setTopTete(0)->setFlashTete(false);
        }

        $grimpe = new Grimpe();
        $seance->addGrimpe($grimpe);

        return $grimpe;
    }

    // Changement de salle ou de date : les grimpes existantes doivent rester valides
    private function verifierGrimpesExistantes(Seance $seance): void
    {
        $erreurs = [];
        foreach ($seance->getGrimpes() as $index => $grimpe) {
            $message = $this->verifierLigne($grimpe->getOuverture(), $seance);
            if ($message !== null) {
                $erreurs[sprintf('grimpes[%d].ligne_id', $index)] = $message;
            }
        }

        if ($erreurs !== []) {
            throw new ValidationException($erreurs);
        }
    }

    private function appliquerLigne(Grimpe $grimpe, Champs $champs): void
    {
        $ligneId = $champs->entier('ligne_id', requis: true);
        if ($ligneId === null) {
            return;
        }

        $ligne = $this->ouvertures->find($ligneId);
        $message = $ligne === null ? 'Ligne introuvable.' : $this->verifierLigne($ligne, $grimpe->getSeance());
        if ($message !== null) {
            $champs->erreur('ligne_id', $message);

            return;
        }
        $grimpe->setOuverture($ligne);
    }

    private function appliquerCompteurs(Grimpe $grimpe, Champs $champs): void
    {
        $grimpe->setMontee($champs->entier('montee', min: 0, max: self::MAX_MONTEES) ?? $grimpe->getMontee())
            ->setTop($champs->entier('top', min: 0, max: self::MAX_MONTEES) ?? $grimpe->getTop())
            ->setFlash($champs->booleen('flash', $grimpe->isFlash()))
            ->setMonteeTete($champs->entier('montee_tete', min: 0, max: self::MAX_MONTEES) ?? $grimpe->getMonteeTete())
            ->setTopTete($champs->entier('top_tete', min: 0, max: self::MAX_MONTEES) ?? $grimpe->getTopTete())
            ->setFlashTete($champs->booleen('flash_tete', $grimpe->isFlashTete()));
    }

    private function verifierCoherence(Grimpe $grimpe, Champs $champs): void
    {
        $regles = [
            'top' => $grimpe->getTop() > $grimpe->getMontee(),
            'flash' => $grimpe->isFlash() && $grimpe->getTop() < 1,
            'top_tete' => $grimpe->getTopTete() > $grimpe->getMonteeTete(),
            'flash_tete' => $grimpe->isFlashTete() && $grimpe->getTopTete() < 1,
            'montee_tete' => $this->grimpeEnTete($grimpe) && $grimpe->getOuverture()?->isEnTete() === false,
        ];
        $messages = [
            'top' => 'Le nombre de tops ne peut pas dépasser le nombre de montées.',
            'flash' => 'Un flash implique au moins un top.',
            'top_tete' => 'Le nombre de tops ne peut pas dépasser le nombre de montées.',
            'flash_tete' => 'Un flash implique au moins un top.',
            'montee_tete' => 'Cette ligne ne peut pas être faite en tête.',
        ];

        foreach (array_keys(array_filter($regles)) as $champ) {
            $champs->erreur($champ, $messages[$champ]);
        }
    }

    private function grimpeEnTete(Grimpe $grimpe): bool
    {
        return $grimpe->getMonteeTete() > 0 || $grimpe->getTopTete() > 0 || $grimpe->isFlashTete();
    }

    private function verifierLigne(?Ouverture $ligne, ?Seance $seance): ?string
    {
        if ($ligne === null || $seance === null) {
            return null;
        }

        $date = $seance->getDateSeance();
        $montee = $ligne->getDateCreation() <= $date
            && ($ligne->getDateDemontage() === null || $ligne->getDateDemontage() > $date);

        return match (true) {
            $ligne->getSalle() !== $seance->getSalle() => "Cette ligne n'appartient pas à la salle de la séance.",
            !$montee => "Cette ligne n'était pas montée à la date de la séance.",
            default => null,
        };
    }

    private function verifierUnicite(Seance $seance): void
    {
        $existante = $this->seances->findOneBy([
            'utilisateur' => $seance->getUtilisateur(),
            'salle' => $seance->getSalle(),
            'dateSeance' => $seance->getDateSeance(),
        ]);

        if ($existante !== null && $existante !== $seance) {
            throw new ConflictHttpException(sprintf(
                'Une séance existe déjà dans cette salle à cette date (id %d) : ajoutez-y vos grimpes.',
                $existante->getId(),
            ));
        }
    }

    /**
     * @param list<mixed> $grimpes
     */
    private function salleDeLaPremiereLigne(array $grimpes): ?Salle
    {
        $premiere = $grimpes[0] ?? null;
        if (!is_array($premiere) || !is_int($premiere['ligne_id'] ?? null)) {
            return null;
        }

        return $this->ouvertures->find($premiere['ligne_id'])?->getSalle();
    }
}
