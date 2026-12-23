<?php

namespace App\Controller\Api;

use App\Api\Exception\ValidationException;
use App\Api\Presenter;
use App\Entity\Enum\StatutOuverture;
use App\Entity\Enum\TypeOuverture;
use App\Entity\Ouverture;
use App\Entity\Propriete;
use App\Repository\OuvertureRepository;
use App\Repository\ProprieteRepository;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\Routing\Attribute\Route;

/**
 * Topo : les lignes (ouvertures) des salles.
 */
#[Route('/api')]
class LigneController extends AbstractController
{
    public function __construct(private Presenter $presenter)
    {
    }

    /**
     * Filtres : ?salle=ID&type=voie|bloc&statut=actif|demonte|tous (actif par défaut).
     */
    #[Route('/lignes', name: 'api_lignes_liste', methods: ['GET'])]
    public function liste(Request $request, OuvertureRepository $ouvertures): JsonResponse
    {
        $salle = $request->query->has('salle') ? $request->query->getInt('salle') : null;

        $type = null;
        if ($request->query->has('type')) {
            $type = TypeOuverture::tryFrom($request->query->getString('type'))
                ?? throw ValidationException::champ('type', 'Valeurs possibles : voie, bloc.');
        }

        $statut = StatutOuverture::Actif;
        if ($request->query->has('statut')) {
            $valeur = $request->query->getString('statut');
            $statut = $valeur === 'tous' ? null : (StatutOuverture::tryFrom($valeur)
                ?? throw ValidationException::champ('statut', 'Valeurs possibles : actif, demonte, tous.'));
        }

        return $this->json(array_map(
            fn (Ouverture $o) => $this->presenter->ligne($o),
            $ouvertures->rechercher($salle, $type, $statut),
        ));
    }

    #[Route('/lignes/{id}', name: 'api_lignes_detail', requirements: ['id' => '\d+'], methods: ['GET'])]
    public function detail(Ouverture $ouverture): JsonResponse
    {
        return $this->json($this->presenter->ligne($ouverture));
    }

    #[Route('/proprietes', name: 'api_proprietes', methods: ['GET'])]
    public function proprietes(ProprieteRepository $proprietes): JsonResponse
    {
        return $this->json(array_map(
            fn (Propriete $p) => $this->presenter->propriete($p),
            $proprietes->findBy([], ['id' => 'ASC']),
        ));
    }
}
