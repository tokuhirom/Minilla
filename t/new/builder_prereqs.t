use strict;
use warnings;
use utf8;
use Test::More;
use lib "t/lib";
use Util;

use Minilla::CLI::New;
use Minilla::Project;
use Module::CPANfile;

# The builder run by minil has to be in the develop requirements.
my %builder = (
    Default           => 'Module::Build::Tiny',
    ModuleBuildTiny   => 'Module::Build::Tiny',
    XS                => 'Module::Build::Tiny',
    ModuleBuild       => 'Module::Build',
    ExtUtilsMakeMaker => undef,
);

for my $profile (sort keys %builder) {
    subtest $profile => sub {
        plan skip_all => 'Devel::PPPort is not installed'
            if $profile eq 'XS' && !eval { require Devel::PPPort; 1 };

        my $guard = pushd(tempdir(CLEANUP => 1));
        Minilla::CLI::New->run('Acme::Foo', '--profile', $profile);
        chdir 'Acme-Foo' or die $!;

        my $project = Minilla::Project->new;
        my $configure = $project->module_maker->prereqs($project)->{configure}{requires};
        my $develop = Module::CPANfile->load('cpanfile')->prereq_specs->{develop}{requires} || {};
        my @builders = grep { /^Module::Build/ } keys %$develop;

        if (my $module = $builder{$profile}) {
            is_deeply \@builders, [$module];
            cmp_ok $develop->{$module}, '==', $configure->{$module}, 'same version as configure';
        } else {
            is_deeply \@builders, [];
        }
    };
}

done_testing;
