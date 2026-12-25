<?php
namespace App\Entity\Enum;

use Symfony\Contracts\Translation\TranslatableInterface;
use Symfony\Contracts\Translation\TranslatorInterface;

enum StatutOuverture: string implements TranslatableInterface
{
    case Actif = 'actif';
    case Demonte = 'demonte';

    /**
     * Libellé traduit (back-office), clé "statut_ouverture.<valeur>" dans translations/.
     */
    public function trans(TranslatorInterface $translator, ?string $locale = null): string
    {
        return $translator->trans('statut_ouverture.' . $this->value, locale: $locale);
    }
}
