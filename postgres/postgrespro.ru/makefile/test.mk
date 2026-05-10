

CC ?= gcc

print-cc:
	echo $(CC)


ifeq ($(origin CC),default)
  CC = gcc
endif


CXX ?= gcc

#ifeq ($(origin CXX),default)
#  CXX = gcc
#endif

print-cxx:
	echo $(CXX)


