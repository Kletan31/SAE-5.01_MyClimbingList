<?php

namespace App\Controller\Admin;

use App\Admin\PerimetreSalles;
use App\Admin\StatistiquesUsage;
use App\Entity\Contest;
use App\Entity\Salle;
use Doctrine\ORM\EntityManagerInterface;
use EasyCorp\Bundle\EasyAdminBundle\Attribute\AdminDashboard;
use EasyCorp\Bundle\EasyAdminBundle\Config\Assets;
use EasyCorp\Bundle\EasyAdminBundle\Config\Dashboard;
use EasyCorp\Bundle\EasyAdminBundle\Config\MenuItem;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractDashboardController;
use Symfony\Component\HttpFoundation\RequestStack;
use Symfony\Component\HttpFoundation\Response;

#[AdminDashboard(routePath: '/admin', routeName: 'admin')]
class DashboardController extends AbstractDashboardController
{
    /** Périodes proposées, en jours */
    public const PERIODES = [7, 30, 90, 365];

    public function __construct(
        private EntityManagerInterface $em,
        private RequestStack $requestStack,
        private PerimetreSalles $perimetre,
        private StatistiquesUsage $statistiques,
    ) {
    }

    public function index(): Response
    {
        $requete = $this->requestStack->getCurrentRequest();
        $periode = (int) $requete?->query->get('periode', 30);
        $periode = in_array($periode, self::PERIODES, true) ? $periode : 30;

        // Salles proposées dans le filtre : celles du périmètre
        $idsPerimetre = $this->perimetre->idsSalles();
        $sallesProposees = $this->em->getRepository(Salle::class)->findBy(
            $idsPerimetre === null ? [] : ['id' => $idsPerimetre ?: [0]],
            ['nom' => 'ASC'],
        );

        // Une salle choisie hors du périmètre est ignorée
        $salleChoisie = null;
        $idSalle = $requete?->query->getInt('salle');
        foreach ($sallesProposees as $salle) {
            if ($salle->getId() === $idSalle) {
                $salleChoisie = $salle;
            }
        }
        $salles = $salleChoisie !== null ? [$salleChoisie->getId()] : $idsPerimetre;

        $fin = new \DateTimeImmutable('today');
        $debut = $fin->modify('-' . ($periode - 1) . ' days');

        return $this->render('admin/dashboard.html.twig', [
            'periodes' => self::PERIODES,
            'periode' => $periode,
            'debut' => $debut,
            'fin' => $fin,
            'salles_proposees' => $sallesProposees,
            'salle_choisie' => $salleChoisie,
            'est_direction' => $this->perimetre->estDirection(),
            'chiffres' => $this->statistiques->chiffresCles($salles, $debut, $fin),
            'semaines' => $this->statistiques->parSemaine($salles, $fin),
            'jours' => $this->statistiques->parJourDeLaSemaine($salles, $debut, $fin),
            'niveaux' => $this->statistiques->topsParNiveau($salles, $debut, $fin),
            'par_salle' => count($sallesProposees) > 1 && $salleChoisie === null
                ? $this->statistiques->seancesParSalle($salles, $debut, $fin)
                : [],
            'populaires' => $this->statistiques->lignesPopulaires($salles, $debut, $fin),
            'a_renouveler' => $this->statistiques->lignesARenouveler($salles, $debut, $fin),
            'contests' => $this->contestsAVenir($salleChoisie, $fin),
        ]);
    }

    /**
     * Contests en cours ou à venir visibles dans le périmètre, avec le remplissage.
     *
     * @return list<array{contest: Contest, statut: string, inscrits: int}>
     */
    private function contestsAVenir(?Salle $salle, \DateTimeImmutable $aujourdhui): array
    {
        $contests = $this->em->createQueryBuilder()
            ->select('c')->from(Contest::class, 'c')
            ->where('c.dateFin >= :aujourdhui')
            ->setParameter('aujourdhui', $aujourdhui)
            ->orderBy('c.dateDebut', 'ASC')
            ->getQuery()->getResult();

        $resultat = [];
        foreach ($contests as $contest) {
            if (!$this->perimetre->peutVoir($contest) || ($salle !== null && !$contest->isProposeDans($salle))) {
                continue;
            }
            $inscrits = $contest->getInscriptions()->filter(
                static fn ($i) => $salle === null || $i->getSalle()?->getId() === $salle->getId()
            )->count();
            $resultat[] = ['contest' => $contest, 'statut' => $contest->getStatut($aujourdhui)->value, 'inscrits' => $inscrits];
        }

        return $resultat;
    }

    public function configureDashboard(): Dashboard
    {
        return Dashboard::new()
            ->setTitle($this->renderView('admin/_logo.html.twig'))
            ->setFaviconPath('admin/favicon.svg')
            // Mode clair / sombre : suit le système, modifiable dans le menu ⚙
            ->setDefaultColorScheme('auto')
            // Langues du back-office (choix gardé en session, voir LangueSubscriber)
            ->setLocales([
                'fr' => 'Français',
                'en' => 'English',
                'es' => 'Español',
                'pt' => 'Português',
            ]);
    }

    public function configureAssets(): Assets
    {
        return Assets::new()->addCssFile('admin/altissimo.css');
    }

    public function configureMenuItems(): iterable
    {
        yield MenuItem::linkToDashboard('menu.tableau_de_bord', 'fa fa-chart-simple');

        yield MenuItem::section('menu.section_salles');
        yield MenuItem::linkTo(SalleCrudController::class, 'entite.salles', 'fas fa-building');
        yield MenuItem::linkTo(OuvertureCrudController::class, 'entite.ouvertures', 'fas fa-route');
        yield MenuItem::linkTo(ProprieteCrudController::class, 'entite.proprietes', 'fas fa-tags');

        yield MenuItem::section('menu.section_grimpeurs');
        yield MenuItem::linkTo(UtilisateurCrudController::class, 'entite.utilisateurs', 'fas fa-users');
        yield MenuItem::linkTo(SeanceCrudController::class, 'entite.seances', 'fas fa-calendar-check');
        yield MenuItem::linkTo(GrimpeCrudController::class, 'entite.grimpes', 'fas fa-mountain');
        yield MenuItem::linkTo(SuiviCrudController::class, 'entite.suivis', 'fas fa-share-nodes');

        yield MenuItem::section('menu.section_contests');
        yield MenuItem::linkTo(ContestCrudController::class, 'entite.contests', 'fas fa-trophy');
        yield MenuItem::linkTo(ContestInscriptionCrudController::class, 'entite.inscriptions', 'fas fa-user-check');
    }
}
