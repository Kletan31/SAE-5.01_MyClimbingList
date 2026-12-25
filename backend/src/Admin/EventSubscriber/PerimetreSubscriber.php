<?php

namespace App\Admin\EventSubscriber;

use App\Admin\PerimetreSalles;
use EasyCorp\Bundle\EasyAdminBundle\Config\Action;
use EasyCorp\Bundle\EasyAdminBundle\Event\AbstractLifecycleEvent;
use EasyCorp\Bundle\EasyAdminBundle\Event\BeforeCrudActionEvent;
use EasyCorp\Bundle\EasyAdminBundle\Event\BeforeEntityDeletedEvent;
use EasyCorp\Bundle\EasyAdminBundle\Event\BeforeEntityPersistedEvent;
use EasyCorp\Bundle\EasyAdminBundle\Event\BeforeEntityUpdatedEvent;
use Symfony\Component\EventDispatcher\EventSubscriberInterface;
use Symfony\Component\Security\Core\Exception\AccessDeniedException;

/**
 * Empêche le staff d'ouvrir, de modifier ou d'enregistrer une entité hors de
 * ses salles, même en forgeant l'URL (les listes sont filtrées par PerimetreSalles).
 */
class PerimetreSubscriber implements EventSubscriberInterface
{
    private const ACTIONS_MODIFICATION = [Action::EDIT, Action::DELETE];

    public function __construct(private PerimetreSalles $perimetre)
    {
    }

    public static function getSubscribedEvents(): array
    {
        return [
            BeforeCrudActionEvent::class => 'verifierAction',
            BeforeEntityPersistedEvent::class => 'verifierEnregistrement',
            BeforeEntityUpdatedEvent::class => 'verifierEnregistrement',
            BeforeEntityDeletedEvent::class => 'verifierEnregistrement',
        ];
    }

    public function verifierAction(BeforeCrudActionEvent $event): void
    {
        $contexte = $event->getAdminContext();
        $entite = $contexte?->getEntity()->getInstance();
        if ($entite === null) {
            return;
        }

        $action = $contexte->getCrud()?->getCurrentAction();
        $autorise = in_array($action, self::ACTIONS_MODIFICATION, true)
            ? $this->perimetre->peutModifier($entite)
            : $this->perimetre->peutVoir($entite);

        if (!$autorise) {
            throw new AccessDeniedException('Cette ressource est hors de vos salles.');
        }
    }

    public function verifierEnregistrement(AbstractLifecycleEvent $event): void
    {
        if (!$this->perimetre->peutModifier($event->getEntityInstance())) {
            throw new AccessDeniedException('Cette ressource est hors de vos salles.');
        }
    }
}
