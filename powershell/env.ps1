# $ENV:PYTHONSTARTUP="/home/.../.pythonrc.py"
# read from home .env
if (Test-Path ~/.env) {
  Read-EnvFile /root/.env;
}
# read from cwd .env
if (Test-Path .env) {
  Read-EnvFile .env;
}
#########################################
# paths
#########################################
$ENV:PATH = "$($ENV:PATH):/root/.avm/bin/";
$ENV:PATH = "$($ENV:PATH):/root/.bb/";
$ENV:PATH = "$($ENV:PATH):/root/.cargo/bin/";
$ENV:PATH = "$($ENV:PATH):/root/.cmux/bin/";
$ENV:PATH = "$($ENV:PATH):/root/.foundry/bin/";
$ENV:PATH = "$($ENV:PATH):/root/.krew/bin/";
$ENV:PATH = "$($ENV:PATH):/root/.local/bin/";
$ENV:PATH = "$($ENV:PATH):/root/.local/share/solana/install/active_release/bin/";
$ENV:PATH = "$($ENV:PATH):/root/.nargo/bin/";
$ENV:PATH = "$($ENV:PATH):/usr/local/go/bin/";
