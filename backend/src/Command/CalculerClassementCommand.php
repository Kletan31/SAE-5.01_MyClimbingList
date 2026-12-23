<?php

namespace App\Command;

use App\Entity\Enum\TypeOuverture;
use App\Service\CalculClassement;
use Symfony\Component\Console\Attribute\AsCommand;
use Symfony\Component\Console\Command\Command;
use Symfony\Component\Console\Input\InputInterface;
use Symfony\Component\Console\Input\InputOption;
use Symfony\Component\Console\Output\OutputInterface;
use Symfony\Component\Console\Style\SymfonyStyle;

/**
 * À planifier une fois par jour (cron), par exemple à 3h : php bin/console app:classement:calculer
 */
#[AsCommand(name: 'app:classement:calculer', description: 'Calcule le classement Alti Ligue du jour (voie et bloc)')]
class CalculerClassementCommand extends Command
{
    public function __construct(private CalculClassement $calcul)
    {
        parent::__construct();
    }

    protected function configure(): void
    {
        $this->addOption('date', null, InputOption::VALUE_REQUIRED, 'Date du classement (AAAA-MM-JJ), aujourd\'hui par défaut');
    }

    protected function execute(InputInterface $input, OutputInterface $output): int
    {
        $io = new SymfonyStyle($input, $output);
        $valeur = $input->getOption('date');
        $date = $valeur !== null ? \DateTimeImmutable::createFromFormat('!Y-m-d', $valeur) : new \DateTimeImmutable('today');
        if ($date === false) {
            $io->error('Date invalide (format attendu : AAAA-MM-JJ).');

            return Command::INVALID;
        }

        foreach (TypeOuverture::cases() as $type) {
            $nombre = $this->calcul->calculer($type, $date);
            $io->writeln(sprintf('%s : %d grimpeurs classés', $type->value, $nombre));
        }
        $io->success('Classement du ' . $date->format('d/m/Y') . ' calculé.');

        return Command::SUCCESS;
    }
}
