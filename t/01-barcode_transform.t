#!/usr/bin/perl

# This file is part of Koha.
#
# Koha is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by
# the Free Software Foundation; either version 3 of the License, or
# (at your option) any later version.
#
# Koha is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with Koha; if not, see <http://www.gnu.org/licenses>.

use Modern::Perl;

use FindBin qw($Bin);
use Test::More tests => 2;

use lib "$Bin/..";
use lib '/kohadevbox/koha/';

use Koha::Plugin::Com::ByWaterSolutions::BarcodeTransformer;

my $yaml;
{
    no warnings 'redefine';
    *Koha::Plugin::Com::ByWaterSolutions::BarcodeTransformer::retrieve_data = sub { $yaml };
}
my $plugin = bless {}, 'Koha::Plugin::Com::ByWaterSolutions::BarcodeTransformer';

sub transform {
    my ( $barcode, $branchcode ) = @_;
    $plugin->barcode_transform( 'item', \$barcode, $branchcode );
    return $barcode;
}

# The first rule matches but has no replacement for this library and no
# _default, so it is skipped without changing the barcode. The second rule
# must still be checked from the start of the barcode.
$yaml = <<'YAML';
item:
  - match: '^0'
    search: '^0'
    replace:
      OTHER: 'X'
  - match: '^0'
    search: '^0+'
    replace: 'Z'
YAML
is( transform( '000123', 'CPL' ), 'Z123',
    'A rule skipped for lack of a branch replacement does not stop the next rule matching' );

# Same, but the first rule is skipped because its search finds nothing.
$yaml = <<'YAML';
item:
  - match: '^0'
    search: 'nomatch'
    replace: 'X'
  - match: '^0'
    search: '^0+'
    replace: 'Z'
YAML
is( transform( '000123', 'CPL' ), 'Z123',
    'A rule whose search finds nothing does not stop the next rule matching' );
