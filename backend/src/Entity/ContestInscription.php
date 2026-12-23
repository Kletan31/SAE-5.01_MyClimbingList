<?php

namespace App\Entity;

use App\Entity\Enum\StatutInscription;
use App\Entity\Trait\Horodatage;
use App\Repository\ContestInscriptionRepository;
use Doctrine\ORM\Mapping as ORM;

/**
 * Participation d'un grimpeur à un contest, dans une salle donnée
 * (un contest peut être proposé dans plusieurs salles).
 */
#[ORM\Entity(repositoryClass: ContestInscriptionRepository::class)]
#[ORM\HasLifecycleCallbacks]
#[ORM\UniqueConstraint(name: 'UNIQ_INSCRIPTION_CONTEST_UTILISATEUR_SALLE', fields: ['contest', 'utilisateur', 'salle'])]
class ContestInscription
{
    use Horodatage;

    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    private ?int $id = null;

    #[ORM\ManyToOne(inversedBy: 'inscriptions')]
    #[ORM\JoinColumn(nullable: false, onDelete: 'CASCADE')]
    private ?Contest $contest = null;

    #[ORM\ManyToOne]
    #[ORM\JoinColumn(nullable: false, onDelete: 'CASCADE')]
    private ?Utilisateur $utilisateur = null;

    #[ORM\ManyToOne]
    #[ORM\JoinColumn(nullable: false)]
    private ?Salle $salle = null;

    #[ORM\Column(length: 10, enumType: StatutInscription::class)]
    private StatutInscription $statut = StatutInscription::Valide;

    public function getId(): ?int
    {
        return $this->id;
    }

    public function getContest(): ?Contest
    {
        return $this->contest;
    }

    public function setContest(?Contest $contest): static
    {
        $this->contest = $contest;

        return $this;
    }

    public function getUtilisateur(): ?Utilisateur
    {
        return $this->utilisateur;
    }

    public function setUtilisateur(?Utilisateur $utilisateur): static
    {
        $this->utilisateur = $utilisateur;

        return $this;
    }

    public function getSalle(): ?Salle
    {
        return $this->salle;
    }

    public function setSalle(?Salle $salle): static
    {
        $this->salle = $salle;

        return $this;
    }

    public function getStatut(): StatutInscription
    {
        return $this->statut;
    }

    public function setStatut(StatutInscription $statut): static
    {
        $this->statut = $statut;

        return $this;
    }

    public function __toString(): string
    {
        return sprintf('%s - %s', $this->contest ?? '?', $this->utilisateur ?? '?');
    }
}
