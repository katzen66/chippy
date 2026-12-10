fib.hex: fib.casm asembler.lsp
	(echo v2.0 raw ; cat <( echo obase=16 ; echo ibase=2) <(cat fib.casm | tr -s '\n' | clisp asembler.lsp 2>/dev/null) |bc) > fib.hex

fib2.hex: fib2.casm asembler2.lsp
	(echo v2.0 raw ; cat <( echo obase=16 ; echo ibase=2) <(cat fib2.casm | clisp asembler2.lsp) |bc) > fib2.hex

