<?php

namespace App\Api;

use App\Entity\Classement;
use App\Entity\Contest;
use App\Entity\ContestInscription;
use App\Entity\ContestResultat;
use App\Entity\Enum\StatutInscription;
use App\Entity\Grimpe;
use App\Entity\Ouverture;
use App\Entity\Propriete;
use App\Entity\Salle;
use App\Entity\Seance;
use App\Entity\Utilisateur;
use Symfony\Component\HttpFoundation\UrlHelper;

/**
 * Format JSON des ressources de l'API (snake_case, dates AAAA-MM-JJ, dates-heures ISO 8601).
 * Les ouvertures sont appelées "lignes" dans l'API, comme dans l'application.
 */
final class Presenter
{
    public const DOSSIER_IMAGES = '/uploads/salles/';
    public const DOSSIER_PLANS = '/uploads/plans/';

    public function __construct(private UrlHelper $urls)
    {
    }

    public function salle(Salle $salle): array
    {
        return [
            'id' => $salle->getId(),
            'nom' => $salle->getNom(),
            'ville' => $salle->getVille(),
            'pays' => $salle->getPays(),
            'image' => $this->url(self::DOSSIER_IMAGES, $salle->getImage()),
            'plan' => $this->url(self::DOSSIER_PLANS, $salle->getPlan()),
            'masquer_cotations_recentes' => $salle->isMasquerCotationsRecentes(),
        ];
    }

    public function propriete(Propriete $propriete): array
    {
        return [
            'id' => $propriete->getId(),
            'nom' => $propriete->getNom(),
            'couleur_hex' => $propriete->getCouleurHex(),
        ];
    }

    public function ligne(Ouverture $ouverture): array
    {
        $nouvelle = $ouverture->isNouvelle();
        // La salle peut masquer la cotation des ouvertures récentes
        $cotationMasquee = $nouvelle && $ouverture->getSalle()?->isMasquerCotationsRecentes();

        return [
            'id' => $ouverture->getId(),
            'salle_id' => $ouverture->getSalle()?->getId(),
            'type' => $ouverture->getType()?->value,
            'cotation' => $cotationMasquee ? null : $ouverture->getCotation(),
            'couleur' => $ouverture->getCouleur(),
            'couleur_hex' => $ouverture->getCouleurHex(),
            'style' => $ouverture->getStyle(),
            'propriete_id' => $ouverture->getPropriete()?->getId(),
            'propriete' => $ouverture->getPropriete() ? $this->propriete($ouverture->getPropriete()) : null,
            'secteur' => $ouverture->getSecteur(),
            'relais' => $ouverture->getRelais(),
            'en_tete' => $ouverture->isEnTete(),
            'nom' => $ouverture->getNom(),
            'ouvreur' => $ouverture->getOuvreur(),
            'date_creation' => $this->date($ouverture->getDateCreation()),
            'statut' => $ouverture->getStatut()->value,
            'date_demontage' => $this->date($ouverture->getDateDemontage()),
            'nouvelle' => $nouvelle,
        ];
    }

    public function utilisateur(Utilisateur $utilisateur): array
    {
        return [
            'id' => $utilisateur->getId(),
            'email' => $utilisateur->getEmail(),
            'nom_utilisateur' => $utilisateur->getNomUtilisateur(),
            'nom' => $utilisateur->getNom(),
            'prenom' => $utilisateur->getPrenom(),
            'genre' => $utilisateur->getGenre(),
            'langue' => $utilisateur->getLangue(),
            'date_inscription' => $this->date($utilisateur->getDateInscription()),
            'salle_favorite_id' => $utilisateur->getSalleFavorite()?->getId(),
        ];
    }

    public function seance(Seance $seance, bool $avecGrimpes = true): array
    {
        $donnees = [
            'id' => $seance->getId(),
            'salle_id' => $seance->getSalle()?->getId(),
            'date' => $this->date($seance->getDateSeance()),
            'nb_grimpes' => $seance->getGrimpes()->count(),
            'cree_le' => $this->dateHeure($seance->getCreeLe()),
            'modifie_le' => $this->dateHeure($seance->getModifieLe()),
        ];
        if ($avecGrimpes) {
            $donnees['grimpes'] = array_map(fn (Grimpe $g) => $this->grimpe($g), $seance->getGrimpes()->toArray());
        }

        return $donnees;
    }

    public function grimpe(Grimpe $grimpe): array
    {
        return [
            'id' => $grimpe->getId(),
            'seance_id' => $grimpe->getSeance()?->getId(),
            'ligne_id' => $grimpe->getOuverture()?->getId(),
            'montee' => $grimpe->getMontee(),
            'top' => $grimpe->getTop(),
            'flash' => $grimpe->isFlash(),
            'montee_tete' => $grimpe->getMonteeTete(),
            'top_tete' => $grimpe->getTopTete(),
            'flash_tete' => $grimpe->isFlashTete(),
        ];
    }

    public function contest(Contest $contest): array
    {
        $participants = $contest->getInscriptions()->filter(
            fn (ContestInscription $i) => $i->getStatut() === StatutInscription::Valide,
        )->count();

        return [
            'id' => $contest->getId(),
            'nom' => $contest->getNom(),
            'description_courte' => $contest->getDescriptionCourte(),
            'description' => $contest->getDescription(),
            'type' => $contest->getDiscipline()?->value,
            'statut' => $contest->getStatut()->value,
            'id_salles' => array_values(array_map(fn (Salle $s) => $s->getId(), $contest->getSalles()->toArray())),
            'date_debut' => $this->date($contest->getDateDebut()),
            'date_fin' => $this->date($contest->getDateFin()),
            'cotation_min' => $contest->getCotationMin(),
            'cotation_max' => $contest->getCotationMax(),
            'id_lignes' => array_values(array_map(fn (Ouverture $o) => $o->getId(), $contest->getOuvertures()->toArray())),
            'payant' => $contest->isPayant(),
            'par_equipe' => $contest->isParEquipe(),
            'avec_zone' => $contest->isAvecZone(),
            'avec_degaines' => $contest->isAvecDegaines(),
            'masquer_cotations' => $contest->isMasquerCotations(),
            'max_participants' => $contest->getMaxParticipants(),
            'nb_participants' => $participants,
        ];
    }

    public function participation(ContestInscription $inscription): array
    {
        return [
            'id_contest' => $inscription->getContest()?->getId(),
            'id_user' => $inscription->getUtilisateur()?->getId(),
            'pseudo' => $inscription->getUtilisateur()?->getNomUtilisateur(),
            'id_salle' => $inscription->getSalle()?->getId(),
            'statut' => $inscription->getStatut()->value,
            'date_inscription' => $this->dateHeure($inscription->getCreeLe()),
        ];
    }

    public function top(ContestResultat $resultat): array
    {
        return [
            'id_contest' => $resultat->getContest()?->getId(),
            'id_user' => $resultat->getUtilisateur()?->getId(),
            'pseudo' => $resultat->getUtilisateur()?->getNomUtilisateur(),
            'id_salle' => $resultat->getOuverture()?->getSalle()?->getId(),
            'id_ligne' => $resultat->getOuverture()?->getId(),
            'top' => $resultat->isTop(),
            'zone' => $resultat->isZone(),
            'degaines' => $resultat->getDegaines(),
            'date' => $this->dateHeure($resultat->getCreeLe()),
        ];
    }

    public function classement(Classement $classement): array
    {
        return [
            'type' => $classement->getType()?->value,
            'date' => $this->date($classement->getDate()),
            'rang' => $classement->getRang(),
            'id_user' => $classement->getUtilisateur()?->getId(),
            'pseudo' => $classement->getUtilisateur()?->getNomUtilisateur(),
            'id_salle' => $classement->getSalle()?->getId(),
            'score' => $classement->getScore(),
            'top' => $classement->getTop(),
            'cotation_max' => $classement->getCotationMax(),
            'en_progression' => $classement->isEnProgression(),
        ];
    }

    private function url(string $dossier, ?string $fichier): ?string
    {
        if ($fichier === null || $fichier === '') {
            return null;
        }
        if (preg_match('#^https?://#', $fichier)) {
            return $fichier;
        }

        return $this->urls->getAbsoluteUrl($dossier . rawurlencode($fichier));
    }

    private function date(?\DateTimeInterface $date): ?string
    {
        return $date?->format('Y-m-d');
    }

    private function dateHeure(?\DateTimeInterface $date): ?string
    {
        return $date?->format(\DATE_ATOM);
    }
}
