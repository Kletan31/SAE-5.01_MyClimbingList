<?php
namespace App\Entity\Enum;

// Un compte n'est pas supprimé directement : il est désinscrit, puis anonymisé (CR du 17/12)
enum StatutUtilisateur: string
{
    case Actif = 'actif';
    case Desinscrit = 'desinscrit';
    case Anonymise = 'anonymise';
}
