<?php
namespace App\Entity\Enum;

// Inscription à un contest : validée d'office, sauf contest payant (validation par le staff)
enum StatutInscription: string
{
    case Valide = 'valide';
    case EnAttente = 'en_attente';
    case Refuse = 'refuse';
}
