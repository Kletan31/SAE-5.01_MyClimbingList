<?php

namespace App\Admin\EventSubscriber;

use App\Entity\Utilisateur;
use Symfony\Component\DependencyInjection\Attribute\Autowire;
use Symfony\Component\EventDispatcher\EventSubscriberInterface;
use Symfony\Component\HttpKernel\Event\RequestEvent;
use Symfony\Component\HttpKernel\KernelEvents;
use Symfony\Component\Security\Http\Event\LoginSuccessEvent;

/**
 * Langue du back-office : celle choisie dans le menu ⚙ (paramètre _locale,
 * gardée en session), sinon celle du profil de l'utilisateur à la connexion.
 * L'API (sans session) n'est pas concernée.
 */
class LangueSubscriber implements EventSubscriberInterface
{
    public const CLE_SESSION = 'mcl_langue';

    /**
     * @param string[] $langues
     */
    public function __construct(
        #[Autowire('%kernel.enabled_locales%')]
        private array $langues,
    ) {
    }

    public static function getSubscribedEvents(): array
    {
        return [
            // Avant le LocaleListener de Symfony (priorité 16)
            KernelEvents::REQUEST => ['appliquerLangue', 20],
            LoginSuccessEvent::class => 'langueDuProfil',
        ];
    }

    public function appliquerLangue(RequestEvent $event): void
    {
        $requete = $event->getRequest();
        if (!$event->isMainRequest() || !preg_match('#^/(admin|login)#', $requete->getPathInfo()) || !$requete->hasSession()) {
            return;
        }

        $session = $requete->getSession();
        $choisie = $requete->query->get('_locale');
        if (is_string($choisie) && in_array($choisie, $this->langues, true)) {
            $session->set(self::CLE_SESSION, $choisie);
        }

        $langue = $session->get(self::CLE_SESSION);
        if (is_string($langue) && in_array($langue, $this->langues, true)) {
            $requete->setLocale($langue);
        }
    }

    public function langueDuProfil(LoginSuccessEvent $event): void
    {
        $utilisateur = $event->getUser();
        $requete = $event->getRequest();
        if (!$utilisateur instanceof Utilisateur || !$requete->hasSession() || $event->getFirewallName() !== 'main') {
            return;
        }

        $session = $requete->getSession();
        if (!$session->has(self::CLE_SESSION) && in_array($utilisateur->getLangue(), $this->langues, true)) {
            $session->set(self::CLE_SESSION, $utilisateur->getLangue());
        }
    }
}
