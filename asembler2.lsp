;; Second assembler for the instruction set described in spec.txt.
;; Supports MOV, ADD and MVI.  Output is one binary byte per line.
;;
;; Encodings:
;;   MOV d s -> 01 ddd sss
;;   ADD s   -> 10 000 sss      (A = A + s)
;;   MVI d i -> 11 ddd 001      followed by the immediate hex byte i

(defparameter *registers*
  '(("A" . 0)
    ("B" . 1)
    ("C" . 2)
    ("D" . 3)
    ("E" . 4)
    ("H" . 5)
    ("L" . 6)
    ("M" . 7)))

(defun whitespacep (char)
  (member char '(#\Space #\Tab #\Return #\Newline) :test #'char=))

(defun tokenize (line)
  "Split LINE on whitespace, discarding a ; comment and empty tokens."
  (let ((comment (position #\; line)))
    (when comment
      (setf line (subseq line 0 comment))))
  (loop with result = '()
        with start = 0
        with length = (length line)
        while (< start length)
        do (cond
             ((whitespacep (char line start))
              (incf start))
             (t
              (let ((end start))
                (loop while (and (< end length)
                                 (not (whitespacep (char line end))))
                      do (incf end))
                (push (subseq line start end) result)
                (setf start end))))
        finally (return (nreverse result))))

(defun fail (lineno control &rest args)
  (error "line ~D: ~?" lineno control args))

(defun register-code (name lineno)
  (let ((entry (assoc (string-upcase name) *registers* :test #'string=)))
    (if entry
        (cdr entry)
        (fail lineno "unknown register ~S" name))))

(defun parse-hex-byte (text lineno)
  (let ((value (string-upcase text)))
    (when (and (>= (length value) 2)
               (string= (subseq value 0 2) "0X"))
      (setf value (subseq value 2)))
    (when (zerop (length value))
      (fail lineno "empty immediate value"))
    (let ((number (handler-case
                      (parse-integer value :radix 16)
                    (error ()
                      (fail lineno "invalid hex immediate ~S" text)))))
      (unless (<= 0 number 255)
        (fail lineno "immediate ~S does not fit in 8 bits" text))
      number)))

(defun byte->binary (byte)
  (format nil "~8,'0b" byte))

(defun assemble-mov (operands lineno)
  (unless (= (length operands) 2)
    (fail lineno "MOV expects 2 operands, got ~D" (length operands)))
  (let ((destination (register-code (first operands) lineno))
        (source (register-code (second operands) lineno)))
    (list (byte->binary (logior #b01000000
                                (ash destination 3)
                                source)))))

(defun assemble-add (operands lineno)
  (unless (= (length operands) 1)
    (fail lineno "ADD expects 1 operand, got ~D" (length operands)))
  (let ((source (register-code (first operands) lineno)))
    ;; CDE is fixed to 000: the accumulator is the destination.
    (list (byte->binary (logior #b10000000 source)))))

(defun assemble-mvi (operands lineno)
  (unless (= (length operands) 2)
    (fail lineno "MVI expects 2 operands, got ~D" (length operands)))
  (let ((destination (register-code (first operands) lineno))
        (immediate (parse-hex-byte (second operands) lineno)))
    (list (byte->binary (logior #b11000000
                                (ash destination 3)
                                #b001))
          (byte->binary immediate))))

(defun assemble-line (line lineno)
  (let ((tokens (tokenize line)))
    (when tokens
      (let ((opcode (string-upcase (first tokens)))
            (operands (rest tokens)))
        (cond
          ((string= opcode "MOV") (assemble-mov operands lineno))
          ((string= opcode "ADD") (assemble-add operands lineno))
          ((string= opcode "MVI") (assemble-mvi operands lineno))
          (t (fail lineno "unknown mnemonic ~S" (first tokens))))))))

(defun quit-with (code)
  #+clisp (ext:exit code)
  #+sbcl (sb-ext:exit :code code)
  #-(or clisp sbcl) (error "Assembly failed with exit code ~D" code))

(defun main ()
  (handler-case
      (let ((bytes '()))
        (loop for line = (read-line *standard-input* nil nil)
              for lineno from 1
              while line
              do (setf bytes (nconc bytes (assemble-line line lineno))))
        (dolist (byte bytes)
          (write-line byte)))
    (error (condition)
      (format *error-output* "Assembly failed: ~A~%" condition)
      (finish-output *error-output*)
      (quit-with 1))))

(main)
