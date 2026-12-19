<?php
declare(strict_types=1);

// Additional application configuration, not an upstream source patch.
// DB_USE_ENCRYPTION alone encrypts but intentionally trusts any certificate.
return ['entity_manager' => ['connection' => ['driverOptions' => [
    'sslmode' => 'verify-full',
    'sslrootcert' => '/etc/ssl/certs/ca-certificates.crt',
]]]];
