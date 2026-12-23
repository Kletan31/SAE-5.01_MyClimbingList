<?php

namespace App\Controller\Admin;

use App\Admin\CloisonneParSalle;
use App\Entity\Seance;
use EasyCorp\Bundle\EasyAdminBundle\Config\Actions;
use EasyCorp\Bundle\EasyAdminBundle\Config\Crud;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractCrudController;
use EasyCorp\Bundle\EasyAdminBundle\Field\AssociationField;
use EasyCorp\Bundle\EasyAdminBundle\Field\DateField;
use EasyCorp\Bundle\EasyAdminBundle\Field\DateTimeField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IdField;

/**
 * @extends AbstractCrudController<Seance>
 */
class SeanceCrudController extends AbstractCrudController
{
    use CloisonneParSalle;

    public static function getEntityFqcn(): string
    {
        return Seance::class;
    }

    public function configureActions(Actions $actions): Actions
    {
        return $this->lectureSeulePourStaff($actions);
    }

    public function configureCrud(Crud $crud): Crud
    {
        return $crud
            ->setEntityLabelInSingular('entite.seance')
            ->setEntityLabelInPlural('entite.seances');
    }

    public function configureFields(string $pageName): iterable
    {
        return [

            IdField::new('id', 'ID')->hideOnForm(),
            AssociationField::new('utilisateur', 'champ.utilisateur'),
            AssociationField::new('salle', 'champ.salle'),
            DateField::new('dateSeance', 'champ.date'),
            AssociationField::new('grimpes', 'champ.grimpes')->hideOnForm(),
            DateTimeField::new('creeLe', 'champ.cree_le')->onlyOnDetail(),
            DateTimeField::new('modifieLe', 'champ.modifie_le')->onlyOnDetail(),
        ];
    }
}
