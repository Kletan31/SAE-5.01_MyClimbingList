<?php

namespace App\Controller\Admin;

use App\Admin\CloisonneParSalle;
use App\Entity\ContestInscription;
use EasyCorp\Bundle\EasyAdminBundle\Config\Action;
use EasyCorp\Bundle\EasyAdminBundle\Config\Actions;
use EasyCorp\Bundle\EasyAdminBundle\Config\Crud;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractCrudController;
use EasyCorp\Bundle\EasyAdminBundle\Field\AssociationField;
use EasyCorp\Bundle\EasyAdminBundle\Field\ChoiceField;
use EasyCorp\Bundle\EasyAdminBundle\Field\DateTimeField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IdField;

/**
 * @extends AbstractCrudController<ContestInscription>
 */
class ContestInscriptionCrudController extends AbstractCrudController
{
    use CloisonneParSalle;

    public static function getEntityFqcn(): string
    {
        return ContestInscription::class;
    }

    public function configureActions(Actions $actions): Actions
    {
        return $actions->add(Crud::PAGE_INDEX, Action::DETAIL);
    }

    public function configureCrud(Crud $crud): Crud
    {
        return $crud
            ->setEntityLabelInSingular('entite.inscription')
            ->setEntityLabelInPlural('entite.inscriptions');
    }

    public function configureFields(string $pageName): iterable
    {
        return [

            IdField::new('id', 'ID')->hideOnForm(),
            AssociationField::new('contest', 'champ.contest'),
            AssociationField::new('utilisateur', 'champ.utilisateur'),
            AssociationField::new('salle', 'champ.salle')
                ->setQueryBuilder(fn ($qb) => $this->sallesDuPerimetre($qb)),
            ChoiceField::new('statut', 'champ.statut')
                
                ->setHelp('aide.inscription_statut'),
            DateTimeField::new('creeLe', 'champ.inscrit_le')->hideOnForm(),
        ];
    }
}
