<?php
namespace App\Entity\Enum;

use Symfony\Contracts\Translation\TranslatableInterface;
use Symfony\Contracts\Translation\TranslatorInterface;

enum TypeOuverture: string implements TranslatableInterface
{
    case Bloc = 'bloc';
    case Voie = 'voie';

    /**
     * Libellé traduit (back-office), clé "type.<valeur>" dans translations/.
     */
    public function trans(TranslatorInterface $translator, ?string $locale = null): string
    {
        return $translator->trans('type.' . $this->value, locale: $locale);
    }
}
