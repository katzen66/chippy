(require "asdf")                              ; gives you uiop
(load (uiop:compile-file* "compiler.lsp"))    ; compile, then load the result
(setf uiop:*image-entry-point* #'main)        ; what runs when the binary starts
(uiop:dump-image "casm-compiler" :executable t)
(uiop:quit 0)                                 ; CLISP keeps running after the dump
