<?php

namespace App\Entity;

use App\Entity\Trait\Horodatage;
use App\Repository\ContestResultatRepository;
use Doctrine\ORM\Mapping as ORM;

/**
 * Résultat d'un grimpeur sur une ouverture d'un contest ("top" côté front).
 * La salle n'est pas stockée : c'est celle de l'ouverture.
 */
#[ORM\Entity(repositoryClass: ContestResultatRepository::class)]
#[ORM\HasLifecycleCallbacks]
#[ORM\UniqueConstraint(name: 'UNIQ_RESULTAT_CONTEST_UTILISATEUR_OUVERTURE', fields: ['contest', 'utilisateur', 'ouverture'])]
class ContestResultat
{
    use Horodatage;

    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    private ?int $id = null;

    #[ORM\ManyToOne]
    #[ORM\JoinColumn(nullable: false, onDelete: 'CASCADE')]
    private ?Contest $contest = null;

    #[ORM\ManyToOne]
    #[ORM\JoinColumn(nullable: false, onDelete: 'CASCADE')]
    private ?Utilisateur $utilisateur = null;

    #[ORM\ManyToOne]
    #[ORM\JoinColumn(nullable: false)]
    private ?Ouverture $ouverture = null;

    #[ORM\Column(options: ['default' => true])]
    private bool $top = true;

    // Utilisé si le contest compte les zones
    #[ORM\Column(options: ['default' => false])]
    private bool $zone = false;

    // Utilisé si le contest compte les dégaines
    #[ORM\Column(nullable: true)]
    private ?int $degaines = null;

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

    public function getOuverture(): ?Ouverture
    {
        return $this->ouverture;
    }

    public function setOuverture(?Ouverture $ouverture): static
    {
        $this->ouverture = $ouverture;

        return $this;
    }

    public function isTop(): bool
    {
        return $this->top;
    }

    public function setTop(bool $top): static
    {
        $this->top = $top;

        return $this;
    }

    public function isZone(): bool
    {
        return $this->zone;
    }

    public function setZone(bool $zone): static
    {
        $this->zone = $zone;

        return $this;
    }

    public function getDegaines(): ?int
    {
        return $this->degaines;
    }

    public function setDegaines(?int $degaines): static
    {
        $this->degaines = $degaines;

        return $this;
    }

    public function __toString(): string
    {
        return sprintf('%s - %s - %s', $this->contest ?? '?', $this->utilisateur ?? '?', $this->ouverture ?? '?');
    }
}
