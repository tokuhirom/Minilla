use strict;
use warnings;
use utf8;
use Test::More;
use lib "t/lib";
use Util;
use Config;

use Minilla::CLI::New;
use Minilla::Project;

my $guard = pushd(tempdir(CLEANUP => 1));
Minilla::CLI::New->run('Acme::Foo', '--profile', 'ExtUtilsMakeMaker');
chdir 'Acme-Foo' or die $!;

subtest 'only t/*.t' => sub {
    unlike slurp('Makefile.PL'), qr/TESTS/, 'MakeMaker default is used';
};

subtest 'tests in subdirectories' => sub {
    mkpath('t/foo/bar');
    mkpath('t/lib');
    spew('t/foo/bar/baz.t', "use Test::More tests => 1;\nok 1, 'nested';\n");
    spew('t/lib/Util.pm', "1;\n");
    git_add('.');
    Minilla::Project->new->regenerate_files;

    like slurp('Makefile.PL'), qr{\Qtest => { TESTS => "t/*.t t/foo/bar/*.t" }\E};

    is system($^X, 'Makefile.PL'), 0;
    my $out = `$Config{make} test 2>&1`;
    is $?, 0 or diag $out;
    like $out, qr/Files=2, Tests=2/, 'make test runs both files' or diag $out;
};

done_testing;
