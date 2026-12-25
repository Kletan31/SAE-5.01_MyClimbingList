<?php

namespace App\Entity;

use App\Entity\Enum\StatutContest;
use App\Entity\Enum\TypeOuverture;
use App\Entity\Trait\Horodatage;
use App\Repository\ContestRepository;
use App\Util\Cotation;
use Doctrine\Common\Collections\ArrayCollection;
use Doctrine\Common\Collections\Collection;
use Doctrine\DBAL\Types\Types;
use Doctrine\ORM\Mapping as ORM;
use Symfony\Component\Validator\Constraints as Assert;
use Symfony\Component\Validator\Context\ExecutionContextInterface;

/**
 * Contest proposé dans une ou plusieurs salles (aucune salle = toutes les salles).
 * Permanent si sans date de fin, sinon évènementiel. Le statut n'est pas stocké : il se déduit des dates.
 */
#[ORM\Entity(repositoryClass: ContestRepository::class)]
#[ORM\HasLifecycleCallbacks]
class Contest
{
    use Horodatage;

    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    private ?int $id = null;

    #[ORM\Column(length: 255)]
    #[Assert\NotBlank]
    private ?string $nom = null;

    #[ORM\Column(length: 255, nullable: true)]
    private ?string $descriptionCourte = null;

    #[ORM\Column(type: Types::TEXT, nullable: true)]
    private ?string $description = null;

    /**
     * Salles où le contest est proposé ; vide = toutes les salles.
     *
     * @var Collection<int, Salle>
     */
    #[ORM\ManyToMany(targetEntity: Salle::class)]
    #[ORM\JoinTable(name: 'contest_salle')]
    private Collection $salles;

    #[ORM\Column(length: 5, enumType: TypeOuverture::class)]
    private ?TypeOuverture $discipline = null;

    #[ORM\Column(length: 30, nullable: true)]
    private ?string $format = null;

    // null = contest permanent
    #[ORM\Column(type: Types::DATE_IMMUTABLE, nullable: true)]
    private ?\DateTimeImmutable $dateDebut = null;

    // null = contest permanent
    #[ORM\Column(type: Types::DATE_IMMUTABLE, nullable: true)]
    private ?\DateTimeImmutable $dateFin = null;

    // Plage de cotations des ouvertures concernées (contests permanents)
    #[ORM\Column(length: 50, nullable: true)]
    private ?string $cotationMin = null;

    #[ORM\Column(length: 50, nullable: true)]
    private ?string $cotationMax = null;

    /**
     * Ouvertures choisies explicitement (contests évènementiels).
     *
     * @var Collection<int, Ouverture>
     */
    #[ORM\ManyToMany(targetEntity: Ouverture::class)]
    #[ORM\JoinTable(name: 'contest_ouverture')]
    private Collection $ouvertures;

    #[ORM\ManyToOne]
    #[ORM\JoinColumn(nullable: true, onDelete: 'SET NULL')]
    private ?Utilisateur $creePar = null;

    // Contest d'origine, pour les contests permanents régénérés
    #[ORM\ManyToOne(targetEntity: self::class)]
    #[ORM\JoinColumn(nullable: true, onDelete: 'SET NULL')]
    private ?Contest $contestInitial = null;

    #[ORM\Column(options: ['default' => true])]
    private bool $visible = true;

    // Payant : les inscriptions sont validées par le staff
    #[ORM\Column(options: ['default' => false])]
    private bool $payant = false;

    #[ORM\Column(options: ['default' => false])]
    private bool $parEquipe = false;

    #[ORM\Column(options: ['default' => true])]
    private bool $permanentActif = true;

    #[ORM\Column(options: ['default' => false])]
    private bool $avecZone = false;

    #[ORM\Column(options: ['default' => false])]
    private bool $avecDegaines = false;

    #[ORM\Column(options: ['default' => false])]
    private bool $masquerCotations = false;

    #[ORM\Column(options: ['default' => false])]
    private bool $trierParNom = false;

    #[ORM\Column(options: ['default' => false])]
    private bool $combine = false;

    #[ORM\Column(nullable: true)]
    #[Assert\Positive]
    private ?int $maxParticipants = null;

    /**
     * @var Collection<int, ContestEquipe>
     */
    #[ORM\OneToMany(targetEntity: ContestEquipe::class, mappedBy: 'contest', cascade: ['persist'], orphanRemoval: true)]
    private Collection $equipes;

    /**
     * @var Collection<int, ContestInscription>
     */
    #[ORM\OneToMany(targetEntity: ContestInscription::class, mappedBy: 'contest', cascade: ['persist'], orphanRemoval: true)]
    private Collection $inscriptions;

    public function __construct()
    {
        $this->salles = new ArrayCollection();
        $this->ouvertures = new ArrayCollection();
        $this->equipes = new ArrayCollection();
        $this->inscriptions = new ArrayCollection();
    }

    #[Assert\Callback]
    public function valider(ExecutionContextInterface $context): void
    {
        if ($this->dateDebut !== null && $this->dateFin !== null && $this->dateFin < $this->dateDebut) {
            $context->buildViolation('La date de fin doit être postérieure à la date de début.')
                ->atPath('dateFin')
                ->addViolation();
        }

        if ($this->cotationMin !== null && $this->cotationMax !== null
            && Cotation::comparer($this->cotationMin, $this->cotationMax) > 0) {
            $context->buildViolation('La cotation minimale doit être inférieure à la cotation maximale.')
                ->atPath('cotationMax')
                ->addViolation();
        }
    }

    public function getStatut(?\DateTimeImmutable $aujourdhui = null): StatutContest
    {
        $aujourdhui ??= new \DateTimeImmutable('today');

        return match (true) {
            $this->dateFin === null => StatutContest::Permanent,
            $this->dateFin < $aujourdhui => StatutContest::Termine,
            $this->dateDebut !== null && $this->dateDebut > $aujourdhui => StatutContest::AVenir,
            default => StatutContest::EnCours,
        };
    }

    public function isPermanent(): bool
    {
        return $this->dateFin === null;
    }

    public function isDansToutesLesSalles(): bool
    {
        return $this->salles->isEmpty();
    }

    public function isProposeDans(Salle $salle): bool
    {
        return $this->isDansToutesLesSalles() || $this->salles->contains($salle);
    }

    /**
     * Une ouverture compte pour le contest si elle est de la bonne discipline, dans une salle du contest,
     * et soit choisie explicitement, soit (sans liste explicite) dans la plage de cotations.
     */
    public function concerne(Ouverture $ouverture): bool
    {
        if ($ouverture->getType() !== $this->discipline
            || $ouverture->getSalle() === null
            || !$this->isProposeDans($ouverture->getSalle())) {
            return false;
        }

        if (!$this->ouvertures->isEmpty()) {
            return $this->ouvertures->contains($ouverture);
        }

        return Cotation::estDansPlage($ouverture->getCotation(), $this->cotationMin, $this->cotationMax);
    }

    public function getId(): ?int
    {
        return $this->id;
    }

    public function getNom(): ?string
    {
        return $this->nom;
    }

    public function setNom(string $nom): static
    {
        $this->nom = $nom;

        return $this;
    }

    public function getDescriptionCourte(): ?string
    {
        return $this->descriptionCourte;
    }

    public function setDescriptionCourte(?string $descriptionCourte): static
    {
        $this->descriptionCourte = $descriptionCourte;

        return $this;
    }

    public function getDescription(): ?string
    {
        return $this->description;
    }

    public function setDescription(?string $description): static
    {
        $this->description = $description;

        return $this;
    }

    /**
     * @return Collection<int, Salle>
     */
    public function getSalles(): Collection
    {
        return $this->salles;
    }

    public function addSalle(Salle $salle): static
    {
        if (!$this->salles->contains($salle)) {
            $this->salles->add($salle);
        }

        return $this;
    }

    public function removeSalle(Salle $salle): static
    {
        $this->salles->removeElement($salle);

        return $this;
    }

    public function getDiscipline(): ?TypeOuverture
    {
        return $this->discipline;
    }

    public function setDiscipline(TypeOuverture $discipline): static
    {
        $this->discipline = $discipline;

        return $this;
    }

    public function getFormat(): ?string
    {
        return $this->format;
    }

    public function setFormat(?string $format): static
    {
        $this->format = $format;

        return $this;
    }

    public function getDateDebut(): ?\DateTimeImmutable
    {
        return $this->dateDebut;
    }

    public function setDateDebut(?\DateTimeImmutable $dateDebut): static
    {
        $this->dateDebut = $dateDebut;

        return $this;
    }

    public function getDateFin(): ?\DateTimeImmutable
    {
        return $this->dateFin;
    }

    public function setDateFin(?\DateTimeImmutable $dateFin): static
    {
        $this->dateFin = $dateFin;

        return $this;
    }

    public function getCotationMin(): ?string
    {
        return $this->cotationMin;
    }

    public function setCotationMin(?string $cotationMin): static
    {
        $this->cotationMin = $cotationMin;

        return $this;
    }

    public function getCotationMax(): ?string
    {
        return $this->cotationMax;
    }

    public function setCotationMax(?string $cotationMax): static
    {
        $this->cotationMax = $cotationMax;

        return $this;
    }

    /**
     * @return Collection<int, Ouverture>
     */
    public function getOuvertures(): Collection
    {
        return $this->ouvertures;
    }

    public function addOuverture(Ouverture $ouverture): static
    {
        if (!$this->ouvertures->contains($ouverture)) {
            $this->ouvertures->add($ouverture);
        }

        return $this;
    }

    public function removeOuverture(Ouverture $ouverture): static
    {
        $this->ouvertures->removeElement($ouverture);

        return $this;
    }

    public function getCreePar(): ?Utilisateur
    {
        return $this->creePar;
    }

    public function setCreePar(?Utilisateur $creePar): static
    {
        $this->creePar = $creePar;

        return $this;
    }

    public function getContestInitial(): ?Contest
    {
        return $this->contestInitial;
    }

    public function setContestInitial(?Contest $contestInitial): static
    {
        $this->contestInitial = $contestInitial;

        return $this;
    }

    public function isVisible(): bool
    {
        return $this->visible;
    }

    public function setVisible(bool $visible): static
    {
        $this->visible = $visible;

        return $this;
    }

    public function isPayant(): bool
    {
        return $this->payant;
    }

    public function setPayant(bool $payant): static
    {
        $this->payant = $payant;

        return $this;
    }

    public function isParEquipe(): bool
    {
        return $this->parEquipe;
    }

    public function setParEquipe(bool $parEquipe): static
    {
        $this->parEquipe = $parEquipe;

        return $this;
    }

    public function isPermanentActif(): bool
    {
        return $this->permanentActif;
    }

    public function setPermanentActif(bool $permanentActif): static
    {
        $this->permanentActif = $permanentActif;

        return $this;
    }

    public function isAvecZone(): bool
    {
        return $this->avecZone;
    }

    public function setAvecZone(bool $avecZone): static
    {
        $this->avecZone = $avecZone;

        return $this;
    }

    public function isAvecDegaines(): bool
    {
        return $this->avecDegaines;
    }

    public function setAvecDegaines(bool $avecDegaines): static
    {
        $this->avecDegaines = $avecDegaines;

        return $this;
    }

    public function isMasquerCotations(): bool
    {
        return $this->masquerCotations;
    }

    public function setMasquerCotations(bool $masquerCotations): static
    {
        $this->masquerCotations = $masquerCotations;

        return $this;
    }

    public function isTrierParNom(): bool
    {
        return $this->trierParNom;
    }

    public function setTrierParNom(bool $trierParNom): static
    {
        $this->trierParNom = $trierParNom;

        return $this;
    }

    public function isCombine(): bool
    {
        return $this->combine;
    }

    public function setCombine(bool $combine): static
    {
        $this->combine = $combine;

        return $this;
    }

    public function getMaxParticipants(): ?int
    {
        return $this->maxParticipants;
    }

    public function setMaxParticipants(?int $maxParticipants): static
    {
        $this->maxParticipants = $maxParticipants;

        return $this;
    }

    /**
     * @return Collection<int, ContestEquipe>
     */
    public function getEquipes(): Collection
    {
        return $this->equipes;
    }

    public function addEquipe(ContestEquipe $equipe): static
    {
        if (!$this->equipes->contains($equipe)) {
            $this->equipes->add($equipe);
            $equipe->setContest($this);
        }

        return $this;
    }

    public function removeEquipe(ContestEquipe $equipe): static
    {
        if ($this->equipes->removeElement($equipe) && $equipe->getContest() === $this) {
            $equipe->setContest(null);
        }

        return $this;
    }

    /**
     * @return Collection<int, ContestInscription>
     */
    public function getInscriptions(): Collection
    {
        return $this->inscriptions;
    }

    public function addInscription(ContestInscription $inscription): static
    {
        if (!$this->inscriptions->contains($inscription)) {
            $this->inscriptions->add($inscription);
            $inscription->setContest($this);
        }

        return $this;
    }

    public function removeInscription(ContestInscription $inscription): static
    {
        if ($this->inscriptions->removeElement($inscription) && $inscription->getContest() === $this) {
            $inscription->setContest(null);
        }

        return $this;
    }

    public function __toString(): string
    {
        return (string) $this->nom;
    }
}
