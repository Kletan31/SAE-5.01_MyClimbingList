<?php

namespace App\Controller\Admin;

use App\Admin\CloisonneParSalle;
use App\Entity\Suivi;
use EasyCorp\Bundle\EasyAdminBundle\Config\Actions;
use EasyCorp\Bundle\EasyAdminBundle\Config\Crud;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractCrudController;
use EasyCorp\Bundle\EasyAdminBundle\Field\AssociationField;
use EasyCorp\Bundle\EasyAdminBundle\Field\DateTimeField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IdField;

/**
 * @extends AbstractCrudController<Suivi>
 */
class SuiviCrudController extends AbstractCrudController
{
    use CloisonneParSalle;

    public static function getEntityFqcn(): string
    {
        return Suivi::class;
    }

    public function configureActions(Actions $actions): Actions
    {
        return $this->lectureSeulePourStaff($actions);
    }

    public function configureCrud(Crud $crud): Crud
    {
        return $crud
            ->setEntityLabelInSingular('entite.suivi')
            ->setEntityLabelInPlural('entite.suivis');
    }

    public function configureFields(string $pageName): iterable
    {
        return [

            IdField::new('id', 'ID')->hideOnForm(),
            AssociationField::new('utilisateur', 'champ.utilisateur_suivi'),
            AssociationField::new('salle', 'champ.salle_autorisee'),
            DateTimeField::new('creeLe', 'champ.autorise_le')->hideOnForm(),
        ];
    }
}
