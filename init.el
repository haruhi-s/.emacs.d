;; bootstrap straight
(defvar bootstrap-version)
(let ((bootstrap-file
       (expand-file-name
        "straight/repos/straight.el/bootstrap.el"
        (or (bound-and-true-p straight-base-dir)
            user-emacs-directory)))
      (bootstrap-version 7))
  (unless (file-exists-p bootstrap-file)
    (with-current-buffer
        (url-retrieve-synchronously
         "https://raw.githubusercontent.com/radian-software/straight.el/develop/install.el"
         'silent 'inhibit-cookies)
      (goto-char (point-max))
      (eval-print-last-sexp)))
  (load bootstrap-file nil 'nomessage))

(straight-use-package 'use-package)
;; straight builds its own `project'; emacs 30 preloads the built-in one. If the
;; built-in loads first, any later (require 'project) — e.g. from eglot — hits
;; the "Feature 'project' is now provided by a different file" guard, which
;; aborts python-mode setup and kills font-lock. Load straight's copy first.
(straight-use-package 'project)
(require 'project)

(require 'autorevert)
(global-auto-revert-mode)

;; general behavior
(defun eval-and-replace-region (expr)
  (interactive (list (read--expression "Eval on region: " "~")))
  (let* ((rbeg (region-beginning))
         (rend (region-end))
         (region (car (read-from-string (buffer-substring rbeg rend))))
         (result (eval `((lambda (~) ,expr) ',region))))
    (kill-region rbeg rend)
    (prin1 result (current-buffer))))
(bind-key* "M-@" 'eval-and-replace-region)

(defun md-align-all-tables ()
  (interactive)
  (save-excursion
    (goto-char (point-min))
    (while (re-search-forward "^[ \t]*|" nil t)
      (markdown-table-align)
      (goto-char (markdown-table-end)))))

(setq ring-bell-function 'ignore) ;; silence
(add-to-list 'auto-mode-alist '("\\.sbclrc\\'" . lisp-mode))
(global-hl-line-mode 1)
(savehist-mode 1)
(defun find-init-el () (interactive) (find-file "~/.emacs.d/init.el"))
(bind-key* "M-m i" 'find-init-el)
(defun find-sbclrc () (interactive) (find-file "~/.sbclrc"))
(bind-key* "M-m s" 'find-sbclrc)
(add-hook 'prog-mode-hook 'display-line-numbers-mode)
(add-hook 'prog-mode-hook 'column-number-mode)
(setq whitespace-style '(face tabs trailing empty space-after-tab tab-mark missing-newline-at-eof))
(setq-default indent-tabs-mode nil)

(defun user-set-font-face (frame)
  (dolist (alist (display-monitor-attributes-list))
    (let* ((height (nth 3 (alist-get 'geometry alist)))
           (frames (alist-get 'frames alist)))
      (when (memq frame frames)
        ( set-face-attribute 'default frame
          :family "Hack Tight" :height 100)))))

(add-hook 'window-size-change-functions 'user-set-font-face)

;; Symbols Hack lacks (spinner frames, ⏺ ⎿, braille...) otherwise fall back to
;; proportional fonts with their own widths/heights, so TUI lines jitter in ghostel.
(dolist (range '((#x2190 . #x22ff) (#x2300 . #x23ff) (#x2460 . #x24ff)
                 (#x25a0 . #x27bf) (#x2800 . #x28ff) (#x2900 . #x2bff)))
  (set-fontset-font t range (font-spec :family "FreeMono") nil 'prepend))
;; CJK: Noto Sans Mono CJK SC copy with Hack Tight's line height and a 2-cell advance (~/.local/share/fonts/tight)
(dolist (cs '(han cjk-misc kana bopomofo (#x3000 . #x303f) (#xff00 . #xffef)))
  (set-fontset-font t cs (font-spec :family "Noto Mono CJK SC Tight")))

(tool-bar-mode -1)
(menu-bar-mode -1)
(setq scroll-conservatively 20)
(setq scroll-margin 5)
(setq kill-whole-line t)
(scroll-bar-mode -1)

(use-package hl-todo :straight t
  :config
  (add-hook 'prog-mode-hook 'hl-todo-mode))

(use-package transpose-frame :straight t
  :config
  (bind-key* "M-t M-f" 'transpose-frame))

(use-package consult :straight t :config
  (global-set-key (kbd "<f1> t") 'consult-theme)
  (defun grep-thing-at-point ()
    (interactive)
    (consult-grep nil (symbol-name (symbol-at-point))))
  (bind-key "<f1> g" 'grep-thing-at-point))

(setq enable-recursive-minibuffers t)

(use-package python :straight t
  :config
  (setq python-interpreter "~/.venv/bin/python")
  (setq python-shell-interpreter "~/.venv/bin/python")
  (bind-key "C-c C-p" 'run-python)
  (add-hook 'inferior-python-mode-hook 'smartparens-mode)
  (add-hook 'inferior-python-mode-hook (lambda () (visual-line-mode -1)))
  (add-hook 'python-mode-hook (lambda () (setq forward-sexp-function nil)))
  (setq python-shell-dedicated 'buffer))

(add-to-list 'auto-mode-alist '("\\.cu\\'" . c++-mode))

(use-package ivy :straight t
  :config
  (defun ivy-switch-buffer ()
  "Switch to another buffer."
  (interactive)
  (ivy-read "Switch to buffer: " #'internal-complete-buffer
            :keymap ivy-switch-buffer-map
            :preselect (buffer-name (current-buffer))
            :action #'ivy--switch-buffer-action
            :matcher #'ivy--switch-buffer-matcher
            :caller 'ivy-switch-buffer))
  (setq-default ivy-use-virtual-buffers t)
  ;; C-k in the buffer switcher: kill the buffer even when it is the last one of
  ;; another perspective (persp-maybe-kill-buffer would only drop it from this one).
  (define-advice ivy--kill-buffer-or-virtual (:around (f buffer) persp-really-kill)
    (let ((kill-buffer-query-functions
           (remq 'persp-maybe-kill-buffer kill-buffer-query-functions)))
      (funcall f buffer)))
  (setq ivy-re-builders-alist '((t . orderless-ivy-re-builder))))

(use-package perspective :straight t
  :custom
  (persp-mode-prefix-key (kbd "M-m p"))
  :init
  (persp-mode)
  :config
  (bind-key* "M-m M-s" 'persp-switch))

(use-package treemacs :straight t)

(use-package all-the-icons :straight t)

(use-package kaolin-themes :straight t
  :config
  (load-theme 'kaolin-valley-dark t)
  (kaolin-treemacs-theme))

(use-package orderless :straight t
  :config
  (setq-default completion-styles '(orderless flex basic))
  (setq orderless-component-separator "[ &]"))

(use-package vertico :straight t
  :config
  (vertico-mode 1)
  (setq completion-in-region-function #'consult-completion-in-region))

(defun copy-all-or-region ()
  (interactive)
  (if (use-region-p)
      (progn
        (kill-new (buffer-substring (region-beginning) (region-end)))
        (message "Copied selection.")
        (deactivate-mark))
    (progn
      (kill-new (buffer-string))
      (message "Copied buffer."))))

(global-set-key (kbd "M-w") 'copy-all-or-region)

(defun my/drop-stale-selection (type)
  "Forget selection TYPE if Emacs wrongly believes it still owns it.
The X server ignores a claim older than another program's copy, but
Emacs records it as successful (bug#82091) and then never asks X again."
  (when (and (eq window-system 'x) (gui-backend-selection-owner-p type))
    (ignore-errors
      (let ((ours (x-get-selection-internal type 'TIMESTAMP))
            ;; An uninterned symbol misses Emacs's own record, so this asks X.
            (real (x-get-selection-internal (make-symbol (symbol-name type))
                                            'TIMESTAMP)))
        (unless (and (integerp real)
                     (= (logand real #xffffffff) (logand ours #xffffffff)))
          ;; X ignores this old timestamp too, so the real owner is unaffected.
          (x-disown-selection-internal type ours))))))
(advice-add 'gui--selection-value-internal :before #'my/drop-stale-selection)

(global-set-key (kbd "C-h") 'backward-delete-char-untabify)
(global-set-key (kbd "C-a") 'beginning-of-visual-line)
(global-set-key (kbd "C-e") 'end-of-visual-line)
(global-visual-line-mode 't)

(require 'conf-mode)
(cl-flet ((frob (key func)
            (define-key text-mode-map key func)
            (define-key prog-mode-map key func)
            (define-key conf-unix-mode-map key func)))
  (frob (kbd "C-M-r") 'replace-string)
  (frob (kbd "C-M-S-r") 'replace-regexp)
  (frob (kbd "M-n") 'forward-paragraph)
  (frob (kbd "M-p") 'backward-paragraph))

(bind-key* "M-m b s" 'scratch-buffer)
(setq-default initial-major-mode 'lisp-interaction-mode)
(bind-key* "C-(" 'split-window-horizontally)
(bind-key* "C--" 'split-window-vertically)
(bind-key* "C-S-<left>" 'windmove-left)
(bind-key* "C-S-<right>" 'windmove-right)
(bind-key* "C-S-<up>" 'windmove-up)
(bind-key* "C-S-<down>" 'windmove-down)
(bind-key* "C-S-w" 'delete-window)
(bind-key* "C-w" 'kill-region)

(use-package winum :straight t)
(winum-mode)
(bind-key* "M-m w d" 'delete-window)
(bind-key* "M-m w /" 'split-window-horizontally)
(bind-key* "M-m w -" 'split-window-vertically)
(bind-key* "M-1" 'winum-select-window-1)
(bind-key* "M-2" 'winum-select-window-2)
(bind-key* "M-3" 'winum-select-window-3)
(bind-key* "M-4" 'winum-select-window-4)
(bind-key* "M-5" 'winum-select-window-5)

(bind-key* "C-x C-b" 'persp-ivy-switch-buffer)
(bind-key* "M-m M-b" 'ivy-switch-buffer)
(bind-key* "M-m b d" 'bury-buffer)
(bind-key* "M-m M-p" 'previous-buffer)
(bind-key* "M-m M-n" 'next-buffer)
(bind-key* "M-m M-d" 'bury-buffer)
(bind-key* "M-m b w" 'read-only-mode)

(bind-key* "C-M-p" 'backward-paragraph)
(bind-key* "C-M-n" 'forward-paragraph)

(use-package hideshow :straight t
  :config (add-hook 'prog-mode-hook 'hs-minor-mode))

(bind-key* "M-z" 'hs-hide-level)
(bind-key* "M-j" 'hs-show-block)
(bind-key* "C-M-j" 'hs-show-block)
(bind-key* "M-k" 'hs-toggle-hiding)

;; packages

(require 'subr-x)
(use-package alist :straight apel :demand t)

(use-package magit :straight t)

(use-package image-mode :straight t
  :config
  (define-key image-mode-map (kbd "=") 'image-increase-size)
  (define-key image-mode-map (kbd "-") 'image-decrease-size))

(use-package company :straight t
  :hook (python-mode . company-mode)

  :custom
  (company-idle-delay 0.05)
  (company-minimum-prefix-length 1)

  :config
  (setf company-backends '(company-capf company-files))
  (setq company-global-modes '(not org-mode))
  (global-company-mode -1)
  ;; The inferior python runs on mia0 (TRAMP): capf completion queries the REPL
  ;; synchronously, so every keystroke pause cost a network round trip — and
  ;; froze emacs whenever the remote REPL was busy computing. Use buffer-local
  ;; word completion in python buffers instead (instant, no network); native
  ;; shell completion is also TRAMP-unsafe.
  (setq python-shell-completion-native-enable nil)
  (defun my/python-company-local ()
    ;; capf is served by eglot (local pylsp/jedi: names, attributes, kwarg=).
    ;; Drop python.el's REPL-querying capf so completion can never block on the
    ;; remote (mia0) inferior process, even if eglot is off.
    (remove-hook 'completion-at-point-functions #'python-completion-at-point t)
    (setq-local company-backends '(company-capf company-dabbrev-code company-files))
    (setq-local company-dabbrev-code-everywhere t))
  (add-hook 'python-mode-hook #'my/python-company-local))

(use-package eglot
  :hook (python-mode . eglot-ensure)
  :config
  ;; absolute path: emacs' desktop-launcher PATH doesn't include ~/.venv/bin
  (add-to-list 'eglot-server-programs
               '(python-mode . ("/home/a/.venv/bin/pylsp")))
  ;; research files use `from base import *`: pyflakes can't see through star
  ;; imports and would wavy-underline half the buffer. Keep jedi completion,
  ;; drop the linters.
  (setq-default eglot-workspace-configuration
                '(:pylsp (:plugins (:pyflakes (:enabled :json-false)
                                    :pycodestyle (:enabled :json-false)
                                    :mccabe (:enabled :json-false))))))

(use-package paredit :straight t
  :bind
  ( :map paredit-mode-map
    ("C-j") ("C-m") ("C-h")
    ("<backspace>" . 'paredit-backward-delete)
    ("M-C" . 'paredit-convolute-sexp))
  :config
  (define-advice paredit-kill (:around (fn &rest args) u-kill)
    (let* ((cur (point)) (bol (pos-bol)) (eol (pos-eol))
           (end (save-excursion (paredit-forward-sexps-to-kill cur eol) (point))))
      (if (and (eq cur bol)
               (not (eq ?\C-j (char-before (1- cur))))
               (eq ?\C-j (char-after end))
               (eq ?\C-j (char-after (1+ end))))
          (kill-region cur (1+ end)) (apply fn args))))
  (advice-add 'paredit-kill :after 'fixup-whitespace)
  (define-advice paredit-kill (:after (&rest _args) u-indent)
    (save-excursion (paredit-indent-sexps))))

(use-package paren-face :straight t)

(use-package cmake-mode :straight t)

(use-package smartparens :straight t
  :config
  (add-hook 'prog-mode-hook 'smartparens-mode))

(use-package rainbow-delimiters :straight t)

(defun u-lisp-config ()
  (rainbow-delimiters-mode 1)
  (when (fboundp 'smartparens-mode) (smartparens-mode -1))
  (paredit-mode t)
  (paren-face-mode t)
  ;; (auto-highlight-symbol-mode 1)
  (setq-local tab-always-indent 'complete))

(defun u-minibuffer-setup ()
  (when (memq this-command '(eval-expression
                             eval-and-replace-region))
    (u-lisp-config)))

(add-hook 'minibuffer-setup-hook 'u-minibuffer-setup)
(add-hook 'lisp-mode-hook 'u-lisp-config)
(add-hook 'lisp-mode-hook 'whitespace-mode)
(add-hook 'emacs-lisp-mode-hook 'u-lisp-config)
(add-hook 'emacs-lisp-mode-hook 'whitespace-mode)
(add-hook 'inferior-scheme-mode-hook 'u-lisp-config)

(define-key emacs-lisp-mode-map (kbd "C-j") 'eval-print-last-sexp)

(use-package popup :straight t)
(use-package pyim :straight t
  :config
  (setq pyim-page-length 5)
  (pyim-default-scheme 'microsoft-shuangpin)
  ;; (bind-key* "M-i" 'pyim-deactivate)
  ;; (bind-key* "M-o" 'pyim-activate)
  (define-key pyim-mode-map "." #'pyim-next-page)
  (define-key pyim-mode-map "," #'pyim-previous-page)
  (setq-default pyim-punctuation-translate-p '(no))
  (setq-default pyim-pinyin-fuzzy-alist '())
  (setq-default pyim-enable-shortcode nil)
  (setq-default pyim-candidates-search-buffer-p nil)
  (require 'popup)
  (setq pyim-page-tooltip 'popup))

(use-package pyim-basedict :straight t
  :config
  (pyim-basedict-enable))

(use-package ghostel
  :straight (ghostel :type git :host github :repo "dakra/ghostel"
                     :files (:defaults "etc" "src" "vendor" "build.zig"
                                       "build.zig.zon" "symbols.map"))
  :defer t
  :init
  ;; Keep the native module outside straight's build dir so rebuilds keep it.
  (setq ghostel-module-directory (locate-user-emacs-file "ghostel/"))
  (bind-key* (kbd "M-t M-t") 'ghostel-new)
  (defun my/ghostel-cycle (direction)
    (require 'ghostel)
    (let ((buffers (ghostel-buffer-list)))
      (ghostel--cycle (if (and (bound-and-true-p persp-mode)
                               (not current-prefix-arg))
                          (persp-buffer-list-filter buffers t)
                        buffers)
                      direction "No ghostel buffers" "Only one ghostel buffer")))

  (bind-key* (kbd "M-t M-p") (lambda () (interactive) (my/ghostel-cycle -1)))
  (bind-key* (kbd "M-t M-n") (lambda () (interactive) (my/ghostel-cycle +1)))
  :config
  (setq ghostel-buffer-name-function
        (lambda (title) (and title (format "*ghostel<%s>*" title))))
  ;; Bytes, not lines: about 90k rows at 80 columns.
  (setq ghostel-max-scrollback (* 64 1024 1024))
  ;; Let remote tmux (over ssh) copy to the local clipboard via OSC 52.
  (setq ghostel-enable-osc52 t)
  ;; Align the grid to the window top like vterm. The default pixel anchor
  ;; aligns the last row to the window bottom, which leaves a clipped
  ;; scrollback row above the first row when the height is not a whole number
  ;; of rows.
  (setq ghostel--pixel-anchor-supported-p nil)

  ;; Type passwords in the terminal, which shows nothing, instead of in
  ;; `read-passwd'. Line mode keeps `read-passwd': it would show the text.
  (defun my/ghostel-read-passwd-p (buf)
    (and (buffer-live-p buf)
         (eq (buffer-local-value 'ghostel--input-mode buf) 'line)))
  (advice-add 'ghostel--confirm-and-prompt :before-while #'my/ghostel-read-passwd-p)
  (defun my/ghostel-hide-password-keys ()
    "Keep keys typed at a password prompt out of `view-lossage' and macros."
    (setq-local inhibit--record-char ghostel--password-mode-p))
  (advice-add 'ghostel--detect-password-prompt :after #'my/ghostel-hide-password-keys)
  (defun my/ghostel-password-skip-pyim (orig key)
    "Pass KEY through at a password prompt; pyim would show it as preedit."
    (if (bound-and-true-p ghostel--password-mode-p) (list key) (funcall orig key)))
  (advice-add 'pyim-input-method :around #'my/ghostel-password-skip-pyim)

  (defun my/ghostel-send-Ck ()
    "Copy the rest of the line to the kill ring, then send `C-k'."
    (interactive)
    (kill-new (buffer-substring-no-properties (point) (line-end-position)))
    (ghostel-send-key "k" "ctrl"))

  (defvar my/ghostel-wheel-multiplier 1
    "Extra factor applied to the number of wheel steps sent to the program.")
  (defun my/ghostel-wheel (event)
    "Forward a wheel EVENT to the program running in ghostel.
Send mouse wheel presses when the program tracks the mouse, arrow keys
otherwise."
    (interactive "e")
    (with-current-buffer (window-buffer (ghostel--event-window event))
      (if (not (and ghostel--term (ghostel--terminal-input-mode-p)))
          (mwheel-scroll event)
        (let* ((up (memq (event-basic-type event) '(wheel-up mouse-4)))
               (base (car mouse-wheel-scroll-amount))
               (n (* my/ghostel-wheel-multiplier
                     (if (numberp base) base 1)
                     (if mouse-wheel-progressive-speed
                         (event-click-count event)
                       1)
                     (event-line-count event))))
          (setq n (max 1 (round n)))
          (if (ghostel--mouse-tracking-p ghostel--term)
              (let ((cell (ghostel--posn-cell (event-start event))))
                (dotimes (_ n)
                  (ghostel--mouse-event ghostel--term 0 (if up 4 5)
                                        (cdr cell) (car cell) 0)))
            (dotimes (_ n)
              (ghostel-send-key (if up "up" "down"))))))))

  (dolist (map (list ghostel-mode-map ghostel-char-mode-map))
    (dolist (k '("s-<wheel-up>" "s-<wheel-down>" "s-<mouse-4>" "s-<mouse-5>"))
      (define-key map (kbd k) #'my/ghostel-wheel)))
  (define-key ghostel-semi-char-mode-map (kbd "C-k") #'my/ghostel-send-Ck)
  (define-key ghostel-semi-char-mode-map (kbd "C-c C-j") #'ghostel-copy-mode)
  (define-key ghostel-readonly-mode-map (kbd "C-c C-k") #'ghostel-semi-char-mode))

(use-package auto-highlight-symbol :straight t
  :config
  (global-auto-highlight-symbol-mode 1)
  (setq ahs-idle-interval 0))

;; (use-package undo-tree :straight t
;;   :config
;;   (global-undo-tree-mode))

(use-package clang-format :straight t
  :config
  (setq-default clang-format-executable "/home/a/.local/bin/clang-format")
  (defun save-and-format-buffer ()
    (interactive)
    (clang-format-buffer)
    (save-buffer))
  (add-hook 'c++-mode-hook
            (lambda () (local-set-key (kbd "C-x C-s") 'save-and-format-buffer))))

(use-package swiper :straight t
  :config
  (global-set-key (kbd "C-t") 'swiper-thing-at-point)
  (global-set-key (kbd "C-s") 'swiper-isearch)
  (global-set-key (kbd "C-r") 'swiper-isearch-backward))

(use-package slime-company :straight t)

(use-package slime :straight t
  :bind (:map slime-repl-mode-map
              ("M-r")
              ("M-s")
              ("C-s" . consult-history)
              ("C-r" . consult-history))
  :config
  (set-alist 'consult-mode-histories 'slime-repl-mode '(slime-repl-input-history))
  (setq-default company-backends (cons 'company-slime (remove 'company-slime company-backends)))
  (slime-setup '(slime-company slime-fancy slime-quicklisp slime-asdf slime-media slime-parse slime-mrepl))
  (add-hook 'slime-mode-hook 'u-lisp-config)
  (add-hook 'slime-repl-mode-hook 'u-lisp-config)
  (bind-key* (kbd "M-t M-s") 'slime-repl)
  (define-key slime-mode-map (kbd "C-M-a") 'slime-beginning-of-defun)
  (define-key slime-mode-map (kbd "C-M-e") 'slime-end-of-defun)
  (define-key slime-mode-map (kbd "M-p") 'backward-paragraph)
  (define-key slime-mode-map (kbd "M-n") 'forward-paragraph)
  (define-key slime-mode-map (kbd "M-r") nil)
  (defun ora-slime-completion-in-region (_fn completions start end)
    (funcall completion-in-region-function start end completions nil))
  (advice-add
   'slime-display-or-scroll-completions
   :around #'ora-slime-completion-in-region)
  (setq-default
   inferior-lisp-program "sbcl"
   slime-lisp-implementations
   `((sbcl ("sbcl" "--dynamic-space-size" "24000" "--control-stack-size" "2"))))
  )

(use-package telega :straight t
  :config
  (bind-key (kbd "C-M-c") nil telega-chat-mode-map)
  (bind-key* "C-c C-t C-t" 'telega)
  (setq telega-avatar-workaround-gaps-for '(return t)))

(use-package org-download :straight t
  :ensure t
  :after org
  :config
  (setq-default
   org-download-image-dir "assets"
   ;; Basename setting seems to be simply ignored.
   org-download-screenshot-basename ".org.png"
   org-download-timestamp "org_%Y%m%d-%H%M%S_"
   org-download-heading-lvl nil)
  (defun paste-screenshot-to-telega ()
      (interactive)
    (shell-command-to-string
     (format org-download-screenshot-method
             org-download-screenshot-file))
    (let ((file  "/tmp/screenshot.png")
          (as-file-p current-prefix-arg))
      (telega-buffer-file-send
       file (telega-completing-read-chat
             (format "Send %s(%s) to chat: "
                     (cond ((listp file)
                            (format "%d FILES" (length file)))
                           (t "FILE"))
                     (if as-file-p
                         "as file"
                       "autodetect"))))))
  (global-set-key (kbd "C-M-y") 'paste-screenshot-to-telega)
  :custom
  ;; needs xclip, which is not installed here: C-M-y sends nothing until it is
  (org-download-screenshot-method
   (cond
    ((eq system-type 'gnu/linux)
     "xclip -selection clipboard -t image/png -o > '%s'"))))

(use-package lsp-mode :straight t
  :ensure t
  :commands lsp
  :config
  (setq ccls-initialization-options
        '(:clang
          (:extraArgs
           ["-I/usr/include/c++/13"       ; Adjust number to match your installed GCC version
            "-I/usr/include/x86_64-linux-gnu/c++/13"
            "-D__cpp_concepts=202002L"]   ; clang 18 + libstdc++ 13: enables std::expected
           :excludeArgs []))))

(setq lsp-diagnostics-provider :flymake)

(use-package ccls :straight t
  :ensure t
  :after lsp-mode
  :hook ((c-mode c++-mode objc-mode) . (lambda () (require 'ccls) (lsp-deferred)))
  :config
  (setq ccls-args '("-log-file=/tmp/ccls.log" "-v=1")))

(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(custom-safe-themes
   '("014cb63097fc7dbda3edf53eb09802237961cbb4c9e9abd705f23b86511b0a69"
     "de8f2d8b64627535871495d6fe65b7d0070c4a1eb51550ce258cd240ff9394b0"
     "34cf3305b35e3a8132a0b1bdf2c67623bc2cb05b125f8d7d26bd51fd16d547ec"
     default))
 '(safe-local-variable-directories '("/home/a/claude/qr/")))
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )

(defun my/sync-qr-to-mia0 ()
  (when (and buffer-file-name
             (string-prefix-p (expand-file-name "~/codex/qr/") buffer-file-name)
             (string-suffix-p ".py" buffer-file-name))
    (start-process "qr-sync" nil "rsync" "-a" buffer-file-name
                   "mia0:/home/try507/claude/qr/")))

(add-hook 'after-save-hook #'my/sync-qr-to-mia0)
(load "~/codex/qr/emacs-mia0-setup.el")
