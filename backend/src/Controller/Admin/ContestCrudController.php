<?php

namespace App\Controller\Admin;

use App\Admin\CloisonneParSalle;
use App\Entity\Contest;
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
use EasyCorp\Bundle\EasyAdminBundle\Field\TextareaField;

/**
 * @extends AbstractCrudController<Contest>
 */
class ContestCrudController extends AbstractCrudController
{
    use CloisonneParSalle;

    public static function getEntityFqcn(): string
    {
        return Contest::class;
    }

    public function configureActions(Actions $actions): Actions
    {
        return $actions->add(Crud::PAGE_INDEX, Action::DETAIL);
    }

    public function configureCrud(Crud $crud): Crud
    {
        return $crud
            ->setEntityLabelInSingular('entite.contest')
            ->setEntityLabelInPlural('entite.contests');
    }

    public function configureFields(string $pageName): iterable
    {
        return [

            IdField::new('id', 'ID')->hideOnForm(),
            TextField::new('nom', 'champ.nom'),
            ChoiceField::new('discipline', 'champ.discipline'),
            TextField::new('descriptionCourte', 'champ.description_courte')->hideOnIndex(),
            TextareaField::new('description', 'champ.description')->hideOnIndex(),
            AssociationField::new('salles', 'champ.salles')
                ->setQueryBuilder(fn ($qb) => $this->sallesDuPerimetre($qb))
                ->setRequired(!$this->perimetre->estDirection())
                ->setHelp($this->perimetre->estDirection() ? 'aide.contest_salles' : 'aide.contest_salles_staff'),
            DateField::new('dateDebut', 'champ.debut')->setHelp('aide.contest_permanent'),
            DateField::new('dateFin', 'champ.fin')->setHelp('aide.contest_permanent'),
            TextField::new('cotationMin', 'champ.cotation_min')->hideOnIndex(),
            TextField::new('cotationMax', 'champ.cotation_max')->hideOnIndex(),
            AssociationField::new('ouvertures', 'champ.lignes')
                ->hideOnIndex()
                ->setHelp('aide.contest_lignes'),
            BooleanField::new('visible', 'champ.visible'),
            BooleanField::new('payant', 'champ.payant'),
            BooleanField::new('parEquipe', 'champ.par_equipe')->hideOnIndex(),
            BooleanField::new('avecZone', 'champ.zones')->hideOnIndex(),
            BooleanField::new('avecDegaines', 'champ.degaines')->hideOnIndex(),
            BooleanField::new('masquerCotations', 'champ.masquer_cotations')->hideOnIndex(),
            IntegerField::new('maxParticipants', 'champ.max_participants')->hideOnIndex(),
            AssociationField::new('inscriptions', 'champ.inscriptions')->onlyOnIndex(),
        ];
    }
}
