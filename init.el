;; -*- lexical-binding: t; -*-
(setq gc-cons-threshold (* 100 1024 1024))
(setq custom-file "~/.emacs.d/custom.el")
(load custom-file 'noerror)
(require 'tramp)
(require 'package)
(require 'use-package)

(package-initialize)

(defun magda/theme-randomizer ()
  (interactive)
  (let ((chosen-theme (seq-random-elt '(ef-summer ef-kassio ef-cyprus
                                        ef-arbutus ef-tritanopia-light
                                        ef-duo-light modus-operandi-tinted))))
    (load-theme chosen-theme t)
    (message "Using `%s` theme" chosen-theme)))

(defun magda/fonts ()
  (interactive)
  (set-face-font 'default "Iosevka NFM Medium")
  (set-face-attribute 'default nil :height 200))

(defun magda/colorize-buffer ()
  (ansi-color-apply-on-region compilation-filter-start (point)))

(defun magda/duplicate-line ()
  "Duplicate current line"
  (interactive)
  (let ((column (- (point) (point-at-bol)))
        (line (let ((s (thing-at-point 'line t)))
                (if s (string-remove-suffix "\n" s) ""))))
    (move-end-of-line 1)
    (newline)
    (insert line)
    (move-beginning-of-line 1)
    (forward-char column)))

(add-hook 'compilation-filter-hook 'magda/colorize-buffer)

(defun magda/compile-wrap-login-shell (orig-fun &rest args)
  "Wrap the compile command in `bash --login -c` only for plink TRAMP projects."
  (let ((cmd (or (car args) compile-command)))
    (if (and default-directory
             (string-prefix-p "/plink:" default-directory))
        (apply orig-fun
               (list (concat "bash --login -c " (shell-quote-argument cmd))))
      (apply orig-fun args))))


(defun magda/strip-login-shell-hook ()
  "Strip leading `bash --login -c` from `compile-command` if in a plink TRAMP buffer."
  (when (and default-directory
             (string-prefix-p "/plink:Zone_" default-directory))
    (when (and compile-command (string-prefix-p "bash --login -c " compile-command))
      (let* ((wrapped (string-remove-prefix "bash --login -c " compile-command))
             (args (split-string-and-unquote wrapped "\\\\ ")))
        (setq compile-command (string-join args " "))))))

(defun magda/smaller-font ()
  (face-remap-add-relative 'default :height 0.85))

(advice-add 'compile :around 'magda/compile-wrap-login-shell)
(add-hook 'compilation-mode-hook 'magda/strip-login-shell-hook)
(add-hook 'compilation-mode-hook 'magda/smaller-font)
(add-hook 'tramp-before-open-hook
          (lambda () (setq gc-cons-threshold (* 100 1024 1024))))
(add-hook 'tramp-after-open-hook
          (lambda () (setq gc-cons-threshold (* 8 1024 1024))))

(defun magda/magit-status-temp-tab ()
  "Open Magit in a temporary tab that closes automatically.
Enables `tab-bar-mode` if disabled, restores previous state,
and closes the tab when quitting or killing Magit."
  (interactive)
  (let ((tab-mode-was-enabled (bound-and-true-p tab-bar-mode)))
    (tab-bar-mode 1)
    (tab-bar-new-tab)
    (condition-case err
        (let ((magit-buf (magit-status)))
          (delete-other-windows)
          (let ((close-tab-fn
                 (lambda ()
                   (when (tab-bar-tabs)
                     (tab-bar-close-tab))
                   (unless tab-mode-was-enabled
                     (tab-bar-mode -1)))))
            (with-current-buffer magit-buf
              (add-hook 'kill-buffer-hook close-tab-fn nil t))
            (advice-add 'quit-window :before
                        (lambda (&rest _)
                          (when (eq (current-buffer) magit-buf)
                            (funcall close-tab-fn))))))
      (error
       (message (error-message-string err))
       (when (tab-bar-tabs)
         (tab-bar-close-tab))
       (unless tab-mode-was-enabled
         (tab-bar-mode -1))))))

(defun magda/match-paren (arg)
  (interactive "p")
  (cond ((looking-at "\\s(") (forward-list 1))
        ((looking-back "\\s)") (backward-list 1))
        (t (self-insert-command (or arg 1)))))

(if (daemonp)
	(add-hook 'after-make-frame-functions
			  (lambda (frame)
				(select-frame frame)
				(if (display-graphic-p frame)
					(magda/fonts))))
  (if (display-graphic-p)
	  (magda/fonts)))

(defun magda/move-window-to-edge (dir)
  "Move current window to edge in direction DIR"
  (let* ((buf (current-buffer)))
    (delete-window (selected-window))
    (let ((new-win
           (pcase dir
             ('left  (split-window (frame-root-window) nil 'left))
             ('right (split-window (frame-root-window) nil 'right))
             ('up    (split-window (frame-root-window) nil 'above))
             ('down  (split-window (frame-root-window) nil 'below)))))
      (set-window-buffer new-win buf)
      (select-window new-win))))

(defun magda/vertico-find-file-split (split-fn)
  (vertico-insert)
  (let ((file (minibuffer-contents)))
    (run-at-time 0 nil (lambda ()
                         (funcall split-fn)
                         (other-window 1)
                         (find-file file)))
    (abort-minibuffers)))

(defun trim ()
  (interactive)
  (delete-trailing-whitespace))

(connection-local-set-profile-variables
 'Zone_16-profile
 '((explicit-shell-file-name . "/bin/bash")
   (explicit-bash-args . ("-l"))))

(connection-local-set-profiles
 '(:application tramp :machine "Zone_16")
 'Zone_16-profile)

(setq tramp-use-scp-direct-remote-copying t)
(setq remote-file-name-inhibit-auto-save-visited t)
(setq tramp-allow-unsafe-temporary-files t)
(setq tramp-completion-reread-directory-timeout nil)
(setq vc-ignore-dir-regexp
      (format "%s\\|%s" vc-ignore-dir-regexp tramp-file-name-regexp))

(when (eq system-type 'windows-nt)
  (setq-default explicit-shell-file-name "c:/Program Files/PowerShell/7/pwsh.exe")
  (setq-default explicit-pwsh-args '("-NoLogo")))
(setq shell-history-file-name "~/.emacs.d/.history")
(savehist-mode 1)
(setq auto-save-default nil)
(setq make-backup-files nil)
(setq create-lockfiles nil)
(setq display-line-numbers-type t)
(setq ring-bell-function 'ignore)
(setq split-width-threshold nil)
(setq isearch-lazy-count t)
(setq lazy-count-prefix-format "(%s/%s) ")
(setq inhibit-startup-screen t)
(setq search-whitespace-regexp ".*?")
(setq whitespace-style '(trailing lines space-before-tab
                                  indentation empty space-after-tab
                                  missing-newline-at-eof))
(setq-default indent-tabs-mode nil)
(setq-default tab-width 4)
(setq-default buffer-file-coding-system 'unix)
(setq-default show-trailing-whitespace t)
(blink-cursor-mode)
(add-to-list 'default-frame-alist '(fullscreen . maximized))
(prefer-coding-system 'utf-8-unix)
(blink-cursor-mode 0)
(global-display-line-numbers-mode)
(scroll-bar-mode 0)
(tool-bar-mode 0)
(menu-bar-mode 0)
(show-paren-mode 1)
(delete-selection-mode 1)
(global-whitespace-mode 1)

(require 'ansi-color)

(load "~/.emacs.d/simpc.el")

(require 'simpc-mode)
(add-to-list 'auto-mode-alist '("\\.[hc]\\([hc]\\)?\\(pp\\)?\\'" . simpc-mode))

(use-package which-key
  :ensure t
  :config
  (which-key-mode))

(use-package multiple-cursors
  :ensure t
  :bind(("C-S-c"  . 'mc/edit-lines)
		("C->"     . 'mc/mark-next-like-this)
		("C-<"     . 'mc/mark-previous-like-this)
		("C-c C-<" . 'mc/mark-all-like-this)
		("C-\""    . 'mc/skip-to-next-like-this)
		("C-:"     . 'mc/skip-to-previous-like-this)
		("C-c |"   . 'mc/vertical-align)))

(use-package magit
  :ensure t)

(use-package cmake-mode
  :ensure t)

(use-package modus-themes
  :ensure t)

(use-package ef-themes
  :ensure t)

(use-package wgrep
  :ensure t)

(use-package vertico
  :ensure t
  :config (vertico-mode))

(use-package marginalia
  :ensure t
  :config (marginalia-mode))

(use-package orderless
  :ensure t
  :custom
  (completion-styles '(orderless basic))
  (completion-category-defaults nil))

(use-package move-text
  :ensure t
  :config
  (global-set-key (kbd "M-p") 'move-text-up)
  (global-set-key (kbd "M-<up>") 'move-text-up)
  (global-set-key (kbd "M-n") 'move-text-down)
  (global-set-key (kbd "M-<down>") 'move-text-down))

(use-package objed
  :ensure t
  :config
  (global-set-key (kbd "C-.") 'objed-activate))

(use-package wrap-region
  :ensure t
  :config
  (wrap-region-global-mode 1)

  (wrap-region-add-wrapper "(" ")" "(")
  (wrap-region-add-wrapper "(" ")" ")")
  (wrap-region-add-wrapper "[" "]" "[")
  (wrap-region-add-wrapper "[" "]" "]")
  (wrap-region-add-wrapper "{" "}" "{")
  (wrap-region-add-wrapper "{" "}" "}")
  (wrap-region-add-wrapper "\"" "\"")
  (wrap-region-add-wrapper "'" "'")
  (wrap-region-add-wrapper "*" "*"))

(use-package dired
  :ensure nil
  :config
  (setq dired-use-ls-dired t)
  (setq dired-isearch-filenames 'dwim)
  (setq ls-lisp-use-insert-directory-program     t)
  (setq dired-listing-switches "-lahv --group-directories-first --time-style=long-iso"))

(use-package completion-preview
  :ensure nil
  :hook (prog-mode . completion-preview-mode)
  :bind (:map completion-preview-active-mode-map
              ("TAB" . completion-preview-insert)
              ("C-y" . completion-preview-insert)))

(use-package cape
  :ensure t
  :config
  (dolist (hook '(prog-mode-hook text-mode-hook c-mode-hook c++-mode-hook))
    (add-hook hook (lambda ()
                     (add-to-list 'completion-at-point-functions 'cape-dabbrev)
                     (add-to-list 'completion-at-point-functions 'cape-keyword)
                     (add-to-list 'completion-at-point-functions 'cape-file)))))

(load-file custom-file)
(put 'narrow-to-region 'disabled nil)

(windmove-default-keybindings)
(global-set-key (kbd "%") 'magda/match-paren)
(global-set-key (kbd "C-c <left>")  (lambda () (interactive) (magda/move-window-to-edge 'left)))
(global-set-key (kbd "C-c <right>") (lambda () (interactive) (magda/move-window-to-edge 'right)))
(global-set-key (kbd "C-c <up>")    (lambda () (interactive) (magda/move-window-to-edge 'up)))
(global-set-key (kbd "C-c <down>")  (lambda () (interactive) (magda/move-window-to-edge 'down)))

(global-set-key (kbd "C-c o")   'delete-other-windows)
(global-set-key (kbd "C-c q")   'delete-window)
(global-set-key (kbd "C-c .")   'repeat)
(global-set-key (kbd "C-c j")   'join-line)
(global-set-key (kbd "C-c =")   'balance-windows)
(global-set-key (kbd "C-c C-=") 'indent-region)
(global-set-key (kbd "C-c v")   (lambda () (interactive) (split-window-right) (other-window 1)))
(global-set-key (kbd "C-c s")   (lambda () (interactive) (split-window-below) (other-window 1)))
(global-set-key (kbd "C-c g r") 'revert-buffer)

(global-set-key (kbd "C-c +") 'enlarge-window)
(global-set-key (kbd "C-c -") 'shrink-window)
(global-set-key (kbd "C-c <") 'enlarge-window-horizontally)
(global-set-key (kbd "C-c >") 'shrink-window-horizontally)

(global-set-key (kbd "M-&")     'with-editor-async-shell-command)
(global-set-key (kbd "C-,")     'magda/duplicate-line)
(global-set-key (kbd "C-x C-b") 'ibuffer)
(global-set-key (kbd "C-c u")   'undo-only)
(global-set-key (kbd "C-c r")   'undo-redo)
(global-set-key (kbd "C-o")     'pop-global-mark)
(global-set-key (kbd "C-c C-c") 'compile)
(global-set-key (kbd "C-c TAB") 'indent-relative)
(global-set-key (kbd "C-<tab>") 'completion-at-point)
(global-set-key (kbd "C-x C-q") 'view-mode)
(define-key vertico-map (kbd "C-v")
  (lambda () (interactive)
    (magda/vertico-find-file-split 'split-window-right)))

(define-key vertico-map (kbd "C-s")
  (lambda () (interactive)
    (magda/vertico-find-file-split 'split-window-below)))

(global-unset-key (kbd "C-z"))

(magda/theme-randomizer)
(put 'upcase-region 'disabled nil)

(add-hook 'python-mode-hook
          (lambda ()
            (when (tramp-tramp-file-p default-directory)
              (eldoc-mode -1)
              (setq-local make-backup-files nil))))

(setq gc-cons-threshold (* 8 1024 1024))
