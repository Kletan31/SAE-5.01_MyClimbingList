<?php

namespace App\Command;

use Doctrine\DBAL\Connection;
use Symfony\Component\Console\Attribute\AsCommand;
use Symfony\Component\Console\Command\Command;
use Symfony\Component\Console\Input\InputInterface;
use Symfony\Component\Console\Input\InputOption;
use Symfony\Component\Console\Output\OutputInterface;
use Symfony\Component\Console\Style\SymfonyStyle;
use Symfony\Component\DependencyInjection\Attribute\Autowire;

/**
 * Vide toutes les tables (sauf l'historique des migrations) et remet les identifiants à 1.
 * Utilisée avant de recharger les fixtures pour que les ids restent stables (Montaudran = 1...).
 * Interdite en production.
 */
#[AsCommand(name: 'app:base:vider', description: 'Vide toutes les tables et remet les identifiants à 1 (dev et test uniquement)')]
class ViderBaseCommand extends Command
{
    public function __construct(
        private Connection $connexion,
        #[Autowire('%kernel.environment%')] private string $environnement,
    ) {
        parent::__construct();
    }

    protected function configure(): void
    {
        $this->addOption('force', null, InputOption::VALUE_NONE, 'Confirme la suppression de toutes les données');
    }

    protected function execute(InputInterface $input, OutputInterface $output): int
    {
        $io = new SymfonyStyle($input, $output);

        if ($this->environnement === 'prod') {
            $io->error('Commande interdite en production.');

            return Command::FAILURE;
        }
        if (!$input->getOption('force')) {
            $io->warning(sprintf('Toutes les données de la base "%s" seront supprimées. Relancer avec --force.', $this->connexion->getDatabase()));

            return Command::INVALID;
        }

        $tables = array_filter(
            $this->connexion->fetchFirstColumn('SHOW TABLES'),
            fn (string $nom) => $nom !== 'doctrine_migration_versions',
        );

        // Hors transaction : TRUNCATE valide implicitement les transactions sous MySQL
        $this->connexion->executeStatement('SET FOREIGN_KEY_CHECKS = 0');
        try {
            foreach ($tables as $table) {
                $this->connexion->executeStatement('TRUNCATE TABLE ' . $this->connexion->quoteSingleIdentifier($table));
            }
        } finally {
            $this->connexion->executeStatement('SET FOREIGN_KEY_CHECKS = 1');
        }

        $io->success(sprintf('%d tables vidées.', count($tables)));

        return Command::SUCCESS;
    }
}
