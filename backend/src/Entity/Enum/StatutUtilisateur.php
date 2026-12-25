<?php
namespace App\Entity\Enum;

use Symfony\Contracts\Translation\TranslatableInterface;
use Symfony\Contracts\Translation\TranslatorInterface;

// Un compte n'est pas supprimé directement : il est désinscrit, puis anonymisé (CR du 17/12)
enum StatutUtilisateur: string implements TranslatableInterface
{
    case Actif = 'actif';
    case Desinscrit = 'desinscrit';
    case Anonymise = 'anonymise';

    /**
     * Libellé traduit (back-office), clé "statut_utilisateur.<valeur>" dans translations/.
     */
    public function trans(TranslatorInterface $translator, ?string $locale = null): string
    {
        return $translator->trans('statut_utilisateur.' . $this->value, locale: $locale);
    }
}
