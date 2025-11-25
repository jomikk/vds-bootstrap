

### Glossary

Goal - цель в makefile,


### Macros

Let's create a Makefile with one simple goal - repo - within as: 

```text
# Makefile for manager postgres

HUB=github.com
PROJECT=postgres/postgres

REPO:=~
LINK:=$(HUB)/$(PROJECT)

repo:
    echo -e "\033[36m[Run] repo\033[0m"
    echo "REPO: $(REPO)" 
    echo -e "\033[32m[Ok] repo\033[0m"
```

Tokens such as `echo -e "\033[36m[Run/Ok/...] repo\033[0m"` will define the scope of the target in each goal.

First, note that it is possible to define more common command tokens in the goal:

`echo -e "\033[36m[Run/Ok/...] $@\033[0m"`

where `$@` - name of goal.

Second, we will add logical branching, separating successful, unsuccessful, or partially unsuccessful completion of the goal:

```text
# Makefile for manager postgres

HUB=github.com
PROJECT=postgres/postgres

REPO:=~
LINK:=$(HUB)/$(PROJECT)

repo:
    echo -e "\033[36m[Run] $@\033[0m" && \
    echo "REPO: $(REPO)" \
    && echo -e "\033[32m[Ok] $@\033[0m" || (echo -e "\033[31m[Err] $@\033[0m" && exit 1)
```

Add into Makefile - macros - which is a named sequence of commands:

```text
define begin
echo -e "\033[36m[Run] $@\033[0m" &&
endef

define end
&& echo -e "\033[32m[Ok] $@\033[0m" || (echo -e "\033[31m[Err] $@\033[0m" && exit 1)
endef

define skip
&& echo -e "\033[35m[Skip] $@\033[0m" || exit 1
endef
```

And then the Makefile can be rewritten as:

```text
# Makefile for manager postgres

HUB=github.com
PROJECT=postgres/postgres

REPO:=~
LINK:=$(HUB)/$(PROJECT)

repo:
    $(begin) \
    echo "REPO: $(REPO)" \
    $(end)
    
define begin
  echo -e "\033[36m[Run] $@\033[0m" &&
endef

define end
  && echo -e "\033[32m[Ok] $@\033[0m" || (echo -e "\033[31m[Err] $@\033[0m" && exit 1)
endef

define skip
  && echo -e "\033[35m[Skip] $@\033[0m" || exit 1
endef
```

On tokens such as `$(begin)` and `$(end)` can be treated as operator brackets, 
that require at least one operator (for example, a do-nothing operator `:`) between them.

```text
# Makefile for manager postgres

HUB=github.com
PROJECT=postgres/postgres

REPO:=~
LINK:=$(HUB)/$(PROJECT)

repo:
    $(begin) : $(end)
    $(begin) echo "REPO: $(REPO)" $(end)
    
define begin
  echo -e "\033[36m[Run] $@\033[0m" &&
endef

define end
  && echo -e "\033[32m[Ok] $@\033[0m" || (echo -e "\033[31m[Err] $@\033[0m" && exit 1)
endef

define skip
  && echo -e "\033[35m[Skip] $@\033[0m" || exit 1
endef
```
Run `make -s repo REPO=~`, then output:

```terminaloutput
[Run] repo
[Ok] repo
[Run] repo
REPO: /home/jomikk
[Ok] repo

```

The Makefile became more readable, separating logic and implementation.

The goal before using macros:

```Makefile
clone: repo
	echo -e "\033[36m[Run] clone\033[0m"
	echo "LINK: $(LINK)"
	test -d $(REPO)/$(LINK) \
	&& (git -C $(REPO)/$(LINK) remote -v | grep "git@$(HUB):$(PROJECT).git" && echo -e "\033[35m[Skip] clone\033[0m" || exit 1) \
	|| (git clone git@$(HUB):$(PROJECT).git $(REPO)/$(LINK) && echo -e "\033[32m[Ok] clone\033[0m" || echo -e "\033[31m[Err] clone\033[0m")
```

After:

```Makefile
clone: repo
	$(begin) echo "LINK: $(LINK)" 
	test -d $(REPO)/$(LINK) \
	&& ( git -C $(REPO)/$(LINK) remote -v | grep "git@$(HUB):$(PROJECT).git" $(skip) ) \
	|| ( git clone git@$(HUB):$(PROJECT).git $(REPO)/$(LINK)                 $(end)  )
```

The goal - git-reset, before

```Makefile
git-reset: repo
	echo -e "\033[36m[Run] git-reset\033[0m"
	echo "LINK: $(LINK)"
	git -C $(REPO)/$(LINK) clean -dfxq && git -C $(REPO)/$(LINK) reset --hard \
	&& echo -e "\033[32m[Ok] git-reset\033[0m" || echo -e "\033[31m[Err] git-reset\033[0m"
```

The goal - git-reset, after

```Makefile
git-reset: repo
	$(begin) echo "LINK: $(LINK)" && git -C $(REPO)/$(LINK) clean -dfxq && git -C $(REPO)/$(LINK) reset --hard  $(end)
```

The goal - log, use macros `log-format` because the problem is that if the token variable is defined with % characters, 
which Make will try to interpret as its own patterns.

```Makefile
log: clone
	$(begin) git -C $(REPO)/$(LINK) --no-pager log -n $(GITLOG_COUNT) --pretty=format:$(log-format) --date=iso $(end)
	
	
define log-format
"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
endef
```




