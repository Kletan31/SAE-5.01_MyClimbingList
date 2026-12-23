<?php

namespace App\Controller\Admin;

use App\Admin\CloisonneParSalle;
use App\Entity\Ouverture;
use EasyCorp\Bundle\EasyAdminBundle\Config\Action;
use EasyCorp\Bundle\EasyAdminBundle\Config\Actions;
use EasyCorp\Bundle\EasyAdminBundle\Config\Crud;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractCrudController;
use EasyCorp\Bundle\EasyAdminBundle\Field\AssociationField;
use EasyCorp\Bundle\EasyAdminBundle\Field\BooleanField;
use EasyCorp\Bundle\EasyAdminBundle\Field\ChoiceField;
use EasyCorp\Bundle\EasyAdminBundle\Field\DateField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IdField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IntegerField;
use EasyCorp\Bundle\EasyAdminBundle\Field\TextField;

/**
 * @extends AbstractCrudController<Ouverture>
 */
class OuvertureCrudController extends AbstractCrudController
{
    use CloisonneParSalle;

    public static function getEntityFqcn(): string
    {
        return Ouverture::class;
    }

    public function configureActions(Actions $actions): Actions
    {
        // Une ouverture n'est jamais supprimée : statut "démonté"
        return $actions
            ->add(Crud::PAGE_INDEX, Action::DETAIL)
            ->disable(Action::DELETE, Action::BATCH_DELETE);
    }

    public function configureCrud(Crud $crud): Crud
    {
        return $crud
            ->setEntityLabelInSingular('entite.ouverture')
            ->setEntityLabelInPlural('entite.ouvertures');
    }

    public function configureFields(string $pageName): iterable
    {
        return [

            IdField::new('id', 'ID')->hideOnForm(),
            AssociationField::new('salle', 'champ.salle')
                ->setQueryBuilder(fn ($qb) => $this->sallesDuPerimetre($qb)),
            ChoiceField::new('type', 'champ.type'),
            TextField::new('cotation', 'champ.cotation'),
            AssociationField::new('propriete', 'champ.propriete'),
            TextField::new('style', 'champ.style')->hideOnIndex(),
            TextField::new('nom', 'champ.nom')->hideOnIndex(),
            TextField::new('ouvreur', 'champ.ouvreur')->hideOnIndex(),
            TextField::new('couleur', 'champ.couleur')->hideOnIndex(),
            TextField::new('couleurHex', 'champ.couleur_hex')->hideOnIndex(),
            IntegerField::new('relais', 'champ.relais')->hideOnIndex(),
            TextField::new('secteur', 'champ.secteur')->hideOnIndex(),
            BooleanField::new('enTete', 'champ.en_tete')->setHelp('aide.en_tete'),
            ChoiceField::new('statut', 'champ.statut'),
            DateField::new('dateCreation', 'champ.date_ouverture'),
            DateField::new('dateDemontage', 'champ.date_demontage')
                ->hideOnIndex()
                ->setHelp('aide.date_demontage'),
        ];
    }
}
