<?php

namespace App\Controller\Admin;

use App\Admin\CloisonneParSalle;
use App\Entity\Salle;
use EasyCorp\Bundle\EasyAdminBundle\Config\Action;
use EasyCorp\Bundle\EasyAdminBundle\Config\Actions;
use EasyCorp\Bundle\EasyAdminBundle\Config\Crud;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractCrudController;
use EasyCorp\Bundle\EasyAdminBundle\Field\BooleanField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IdField;
use EasyCorp\Bundle\EasyAdminBundle\Field\TextField;

/**
 * @extends AbstractCrudController<Salle>
 */
class SalleCrudController extends AbstractCrudController
{
    use CloisonneParSalle;

    public static function getEntityFqcn(): string
    {
        return Salle::class;
    }

    public function configureActions(Actions $actions): Actions
    {
        // Le staff peut modifier ses salles, pas en créer ni en supprimer
        return $actions
            ->add(Crud::PAGE_INDEX, Action::DETAIL)
            ->setPermission(Action::NEW, 'ROLE_DIRECTION')
            ->setPermission(Action::DELETE, 'ROLE_DIRECTION')
            ->setPermission(Action::BATCH_DELETE, 'ROLE_DIRECTION');
    }

    public function configureCrud(Crud $crud): Crud
    {
        return $crud
            ->setEntityLabelInSingular('entite.salle')
            ->setEntityLabelInPlural('entite.salles');
    }

    public function configureFields(string $pageName): iterable
    {
        return [

            IdField::new('id', 'ID')->hideOnForm(),
            TextField::new('nom', 'champ.nom'),
            TextField::new('ville', 'champ.ville'),
            TextField::new('pays', 'champ.pays')->setHelp('aide.pays'),
            BooleanField::new('masquerCotationsRecentes', 'champ.masquer_cotations_recentes'),
            TextField::new('image', 'champ.image')->setHelp('aide.image')->hideOnIndex(),
            TextField::new('plan', 'champ.plan')->setHelp('aide.plan')->hideOnIndex(),
        ];
    }
}
