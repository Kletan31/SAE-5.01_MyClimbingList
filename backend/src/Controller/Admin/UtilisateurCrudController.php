<?php

namespace App\Controller\Admin;

use App\Admin\CloisonneParSalle;
use App\Entity\Utilisateur;
use Doctrine\ORM\EntityManagerInterface;
use EasyCorp\Bundle\EasyAdminBundle\Config\Actions;
use EasyCorp\Bundle\EasyAdminBundle\Config\Crud;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractCrudController;
use EasyCorp\Bundle\EasyAdminBundle\Field\AssociationField;
use EasyCorp\Bundle\EasyAdminBundle\Field\ChoiceField;
use EasyCorp\Bundle\EasyAdminBundle\Field\DateTimeField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IdField;
use EasyCorp\Bundle\EasyAdminBundle\Field\TextField;
use Symfony\Component\Form\Extension\Core\Type\PasswordType;
use Symfony\Component\PasswordHasher\Hasher\UserPasswordHasherInterface;

/**
 * @extends AbstractCrudController<Utilisateur>
 */
class UtilisateurCrudController extends AbstractCrudController
{
    use CloisonneParSalle;

    public function __construct(private UserPasswordHasherInterface $passwordHasher)
    {
    }

    public static function getEntityFqcn(): string
    {
        return Utilisateur::class;
    }

    public function configureActions(Actions $actions): Actions
    {
        return $this->lectureSeulePourStaff($actions);
    }

    public function configureCrud(Crud $crud): Crud
    {
        return $crud
            ->setEntityLabelInSingular('entite.utilisateur')
            ->setEntityLabelInPlural('entite.utilisateurs');
    }

    public function configureFields(string $pageName): iterable
    {
        return [

            IdField::new('id', 'ID')->hideOnForm(),
            TextField::new('nomUtilisateur', 'champ.nom_utilisateur'),
            TextField::new('email', 'champ.email'),
            TextField::new('nom', 'champ.nom')->hideOnIndex(),
            TextField::new('prenom', 'champ.prenom')->hideOnIndex(),
            TextField::new('genre', 'champ.genre')->hideOnIndex(),
            TextField::new('langue', 'champ.langue'),
            AssociationField::new('salleFavorite', 'champ.salle_favorite')->hideOnIndex(),
            TextField::new('plainPassword', 'champ.mot_de_passe')
                ->setFormType(PasswordType::class)
                ->setRequired($pageName === Crud::PAGE_NEW)
                ->setHelp($pageName === Crud::PAGE_EDIT ? 'aide.mot_de_passe' : '')
                ->onlyOnForms(),
            ChoiceField::new('roles', 'champ.roles')
                ->setChoices([
                    'role.utilisateur' => 'ROLE_USER',
                    'role.staff' => 'ROLE_STAFF',
                    'role.direction' => 'ROLE_DIRECTION',
                ])
                ->allowMultipleChoices()
                ->renderExpanded(),
            ChoiceField::new('statut', 'champ.statut'),
            DateTimeField::new('dateInscription', 'champ.date_inscription')->hideOnForm(),
            DateTimeField::new('dateDesinscription', 'champ.date_desinscription')->hideOnForm()->hideOnIndex(),
            AssociationField::new('sallesGerees', 'champ.salles_gerees')->hideOnIndex(),
        ];
    }

    public function persistEntity(EntityManagerInterface $entityManager, object $entityInstance): void
    {
        if ($entityInstance instanceof Utilisateur) {
            $this->hasherMotDePasse($entityInstance);
        }
        parent::persistEntity($entityManager, $entityInstance);
    }

    public function updateEntity(EntityManagerInterface $entityManager, object $entityInstance): void
    {
        if ($entityInstance instanceof Utilisateur) {
            $this->hasherMotDePasse($entityInstance);
        }
        parent::updateEntity($entityManager, $entityInstance);
    }

    private function hasherMotDePasse(Utilisateur $utilisateur): void
    {
        $motDePasse = $utilisateur->getPlainPassword();

        // Champ vide en édition : on garde le hash existant
        if ($motDePasse !== null && $motDePasse !== '') {
            $utilisateur->setPassword($this->passwordHasher->hashPassword($utilisateur, $motDePasse));
        }

        // On ne garde jamais le mot de passe en clair en mémoire
        $utilisateur->setPlainPassword(null);
    }
}
