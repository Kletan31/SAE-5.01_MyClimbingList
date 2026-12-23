<?php

namespace App\Controller\Admin;

use App\Admin\CloisonneParSalle;
use App\Entity\Grimpe;
use EasyCorp\Bundle\EasyAdminBundle\Config\Actions;
use EasyCorp\Bundle\EasyAdminBundle\Config\Crud;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractCrudController;
use EasyCorp\Bundle\EasyAdminBundle\Field\AssociationField;
use EasyCorp\Bundle\EasyAdminBundle\Field\BooleanField;
use EasyCorp\Bundle\EasyAdminBundle\Field\DateTimeField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IdField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IntegerField;

/**
 * @extends AbstractCrudController<Grimpe>
 */
class GrimpeCrudController extends AbstractCrudController
{
    use CloisonneParSalle;

    public static function getEntityFqcn(): string
    {
        return Grimpe::class;
    }

    public function configureActions(Actions $actions): Actions
    {
        return $this->lectureSeulePourStaff($actions);
    }

    public function configureCrud(Crud $crud): Crud
    {
        return $crud
            ->setEntityLabelInSingular('entite.grimpe')
            ->setEntityLabelInPlural('entite.grimpes');
    }

    public function configureFields(string $pageName): iterable
    {
        return [

            IdField::new('id', 'ID')->hideOnForm(),
            AssociationField::new('seance', 'champ.seance'),
            AssociationField::new('ouverture', 'champ.ouverture'),
            IntegerField::new('montee', 'champ.montees'),
            IntegerField::new('top', 'champ.tops'),
            BooleanField::new('flash', 'champ.flash'),
            IntegerField::new('monteeTete', 'champ.montees_tete')->hideOnIndex(),
            IntegerField::new('topTete', 'champ.tops_tete')->hideOnIndex(),
            BooleanField::new('flashTete', 'champ.flash_tete')->hideOnIndex(),
            DateTimeField::new('creeLe', 'champ.cree_le')->onlyOnDetail(),
            DateTimeField::new('modifieLe', 'champ.modifie_le')->onlyOnDetail(),
        ];
    }
}
