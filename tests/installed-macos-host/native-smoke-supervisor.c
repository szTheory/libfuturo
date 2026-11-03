#define _POSIX_C_SOURCE 200809L

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <poll.h>
#include <signal.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

enum child_state {
  CHILD_RUNNING,
  CHILD_EXITED,
  CHILD_UNKNOWN,
};

typedef int (*signal_sender)(pid_t child_pid, int signal_number, void *context);
typedef int (*signal_interleave)(pid_t child_pid, void *context);

struct race_control {
  bool simulated_pid_reuse;
  bool signal_sent_to_reused_pid;
  bool interleave_ran;
};

static enum child_state observe_child(pid_t child_pid, int *exit_status,
                                      int *error_number) {
  siginfo_t child_info;
  memset(&child_info, 0, sizeof(child_info));

  for (;;) {
    if (waitid(P_PID, (id_t)child_pid, &child_info,
               WEXITED | WNOHANG | WNOWAIT) == 0) {
      break;
    }
    if (errno != EINTR) {
      *error_number = errno;
      return CHILD_UNKNOWN;
    }
  }

  if (child_info.si_pid == (pid_t)0) {
    return CHILD_RUNNING;
  }

  if (child_info.si_code == CLD_EXITED) {
    *exit_status = child_info.si_status;
  } else if (child_info.si_code == CLD_KILLED ||
             child_info.si_code == CLD_DUMPED) {
    *exit_status = 128 + child_info.si_status;
  } else {
    *exit_status = 255;
  }
  return CHILD_EXITED;
}

static int send_system_signal(pid_t child_pid, int signal_number,
                              void *context) {
  (void)context;
  return kill(child_pid, signal_number);
}

/*
 * The child remains an unreaped direct child through both observations and the
 * signal delivery. waitid(WNOWAIT) reports exit without releasing its PID, so
 * even an exit between the final observation and kill cannot redirect that
 * numeric PID to an unrelated process.
 */
static enum child_state signal_owned_child(pid_t child_pid, int signal_number,
                                           signal_interleave interleave,
                                           signal_interleave before_delivery,
                                           signal_sender sender,
                                           void *context,
                                           int *exit_status,
                                           int *error_number) {
  enum child_state state = observe_child(child_pid, exit_status, error_number);
  if (state != CHILD_RUNNING) {
    return state;
  }

  if (interleave != NULL && interleave(child_pid, context) != 0) {
    *error_number = errno == 0 ? EIO : errno;
    return CHILD_UNKNOWN;
  }

  state = observe_child(child_pid, exit_status, error_number);
  if (state != CHILD_RUNNING) {
    return state;
  }

  if (before_delivery != NULL &&
      before_delivery(child_pid, context) != 0) {
    *error_number = errno == 0 ? EIO : errno;
    return CHILD_UNKNOWN;
  }

  if (sender(child_pid, signal_number, context) == 0) {
    return CHILD_RUNNING;
  }

  *error_number = errno;
  state = observe_child(child_pid, exit_status, error_number);
  return state == CHILD_EXITED ? CHILD_EXITED : CHILD_UNKNOWN;
}

static int reap_child(pid_t child_pid, int *wait_status) {
  pid_t result;
  do {
    result = waitpid(child_pid, wait_status, 0);
  } while (result < (pid_t)0 && errno == EINTR);

  return result == child_pid ? 0 : -1;
}

static int write_status(const char *status_path, const char *state,
                        int value, unsigned long sequence) {
  char temporary_path[4096];
  int path_length = snprintf(temporary_path, sizeof(temporary_path),
                             "%s.tmp.%ld", status_path, (long)getpid());
  if (path_length < 0 || (size_t)path_length >= sizeof(temporary_path)) {
    errno = ENAMETOOLONG;
    return -1;
  }

  int status_fd = open(temporary_path, O_WRONLY | O_CREAT | O_TRUNC, 0600);
  if (status_fd < 0) {
    return -1;
  }

  char status_line[160];
  int line_length;
  if (strcmp(state, "running") == 0) {
    line_length = snprintf(status_line, sizeof(status_line), "%s %lu\n",
                           state, sequence);
  } else if (strcmp(state, "exited") == 0) {
    line_length = snprintf(status_line, sizeof(status_line), "%s %d %lu\n",
                           state, value, sequence);
  } else {
    line_length = snprintf(status_line, sizeof(status_line), "%s %lu %d\n",
                           state, sequence, value);
  }
  if (line_length < 0 || (size_t)line_length >= sizeof(status_line)) {
    (void)close(status_fd);
    (void)unlink(temporary_path);
    errno = EOVERFLOW;
    return -1;
  }

  size_t bytes_written = 0;
  while (bytes_written < (size_t)line_length) {
    ssize_t write_count = write(status_fd, status_line + bytes_written,
                                 (size_t)line_length - bytes_written);
    if (write_count < (ssize_t)0) {
      if (errno == EINTR) {
        continue;
      }
      int saved_errno = errno;
      (void)close(status_fd);
      (void)unlink(temporary_path);
      errno = saved_errno;
      return -1;
    }
    bytes_written += (size_t)write_count;
  }

  int close_status = close(status_fd);
  if (close_status != 0 || rename(temporary_path, status_path) != 0) {
    int saved_errno = errno;
    (void)unlink(temporary_path);
    errno = saved_errno;
    return -1;
  }
  return 0;
}

static int race_test_interleave(pid_t child_pid, void *context) {
  struct race_control *control = (struct race_control *)context;
  control->interleave_ran = true;
  if (kill(child_pid, SIGTERM) != 0) {
    return -1;
  }

  int exit_status = 0;
  int error_number = 0;
  for (int attempt = 0; attempt < 100; ++attempt) {
    enum child_state state = observe_child(child_pid, &exit_status,
                                           &error_number);
    if (state == CHILD_EXITED) {
      /* The unreaped zombie still owns child_pid at the simulated reuse point. */
      control->simulated_pid_reuse = true;
      return 0;
    }
    if (state == CHILD_UNKNOWN) {
      errno = error_number;
      return -1;
    }
    (void)nanosleep(&(struct timespec){.tv_sec = 0, .tv_nsec = 10000000L},
                    NULL);
  }
  errno = ETIMEDOUT;
  return -1;
}

static int race_test_sender(pid_t child_pid, int signal_number,
                            void *context) {
  struct race_control *control = (struct race_control *)context;
  if (control->simulated_pid_reuse) {
    int exit_status = 0;
    int error_number = 0;
    enum child_state state = observe_child(child_pid, &exit_status,
                                           &error_number);
    if (state != CHILD_EXITED) {
      control->signal_sent_to_reused_pid = true;
      errno = state == CHILD_UNKNOWN ? error_number : EBUSY;
      return -1;
    }
  }

  if (kill(child_pid, signal_number) != 0 && errno != ESRCH) {
    return -1;
  }
  return 0;
}

static int run_exit_reuse_control(void) {
  pid_t child_pid = fork();
  if (child_pid < (pid_t)0) {
    (void)perror("native smoke supervisor control: fork");
    return 1;
  }
  if (child_pid == (pid_t)0) {
    for (;;) {
      (void)pause();
    }
  }

  struct race_control control = {false, false, false};
  int exit_status = 0;
  int error_number = 0;
  enum child_state state = signal_owned_child(
      child_pid, SIGTERM, race_test_interleave, NULL, race_test_sender,
      &control, &exit_status, &error_number);

  int wait_status = 0;
  int reap_status = reap_child(child_pid, &wait_status);
  if (state != CHILD_EXITED || !control.interleave_ran ||
      !control.simulated_pid_reuse || control.signal_sent_to_reused_pid ||
      reap_status != 0) {
    (void)fprintf(stderr,
                  "native smoke supervisor control: exit/reuse race was not fenced (state=%d error=%d)\n",
                  (int)state, error_number);
    return 1;
  }

  child_pid = fork();
  if (child_pid < (pid_t)0) {
    (void)perror("native smoke supervisor control: fork");
    return 1;
  }
  if (child_pid == (pid_t)0) {
    for (;;) {
      (void)pause();
    }
  }

  control = (struct race_control){false, false, false};
  state = signal_owned_child(child_pid, SIGUSR1, NULL,
                             race_test_interleave, race_test_sender,
                             &control, &exit_status, &error_number);
  enum child_state final_state = observe_child(child_pid, &exit_status,
                                              &error_number);
  wait_status = 0;
  reap_status = reap_child(child_pid, &wait_status);
  if (state != CHILD_RUNNING || final_state != CHILD_EXITED ||
      !control.interleave_ran || !control.simulated_pid_reuse ||
      control.signal_sent_to_reused_pid || reap_status != 0) {
    (void)fprintf(stderr,
                  "native smoke supervisor control: exit during signal delivery was not fenced (state=%d final=%d error=%d)\n",
                  (int)state, (int)final_state, error_number);
    return 1;
  }

  (void)printf("native_smoke_supervisor: race-control=exit-between-checks-and-delivery,reuse-blocked result=pass\n");
  return 0;
}

static int send_requested_signal(pid_t child_pid, int signal_number,
                                  unsigned long sequence,
                                  const char *status_path) {
  int exit_status = 0;
  int error_number = 0;
  enum child_state state = signal_owned_child(child_pid, signal_number,
                                              NULL, NULL, send_system_signal,
                                              NULL, &exit_status, &error_number);
  if (state == CHILD_EXITED) {
    if (write_status(status_path, "exited", exit_status, sequence) != 0) {
      return -1;
    }
    return 1;
  }
  if (state == CHILD_UNKNOWN) {
    int write_error = write_status(status_path, "unknown", error_number,
                                   sequence);
    return write_error == 0 ? 2 : -1;
  }
  return write_status(status_path, "running", 0, sequence) == 0 ? 0 : -1;
}

static int parse_command(const char *command_line, int *signal_number,
                         unsigned long *sequence) {
  int parsed_signal;
  const char *sequence_text;
  if (strncmp(command_line, "TERM ", 5U) == 0) {
    parsed_signal = SIGTERM;
    sequence_text = command_line + 5U;
  } else if (strncmp(command_line, "KILL ", 5U) == 0) {
    parsed_signal = SIGKILL;
    sequence_text = command_line + 5U;
  } else {
    return -1;
  }

  if (*sequence_text == '\0') {
    return -1;
  }

  unsigned long parsed_sequence = 0UL;
  for (const unsigned char *character =
           (const unsigned char *)sequence_text;
       *character != (unsigned char)'\0'; ++character) {
    if (*character < (unsigned char)'0' ||
        *character > (unsigned char)'9') {
      return -1;
    }
    unsigned long digit =
        (unsigned long)(*character - (unsigned char)'0');
    if (parsed_sequence > (ULONG_MAX - digit) / 10UL) {
      return -1;
    }
    parsed_sequence = parsed_sequence * 10UL + digit;
  }

  if (parsed_sequence == 0UL) {
    return -1;
  }

  *signal_number = parsed_signal;
  *sequence = parsed_sequence;
  return 0;
}

static int run_supervisor(const char *status_path, char **program_argv) {
  pid_t child_pid = fork();
  if (child_pid < (pid_t)0) {
    (void)perror("native smoke supervisor: fork");
    return 2;
  }

  if (child_pid == (pid_t)0) {
    int null_fd = open("/dev/null", O_RDONLY);
    if (null_fd >= 0) {
      (void)dup2(null_fd, STDIN_FILENO);
      if (null_fd != STDIN_FILENO) {
        (void)close(null_fd);
      }
    }
    execv(program_argv[0], program_argv);
    (void)perror("native smoke supervisor: execv");
    _exit(127);
  }

  unsigned long last_sequence = 0;
  if (write_status(status_path, "running", 0, last_sequence) != 0) {
    int saved_errno = errno;
    (void)fprintf(stderr,
                  "native smoke supervisor: cannot write state: %s\n",
                  strerror(saved_errno));
  }

  char input_buffer[512];
  size_t buffered = 0;
  bool discarding_line = false;
  for (;;) {
    int exit_status = 0;
    int error_number = 0;
    enum child_state state = observe_child(child_pid, &exit_status,
                                           &error_number);
    if (state == CHILD_EXITED) {
      if (write_status(status_path, "exited", exit_status,
                       last_sequence) != 0) {
        (void)fprintf(stderr,
                      "native smoke supervisor: cannot publish exit state: %s\n",
                      strerror(errno));
      }
      int wait_status = 0;
      if (reap_child(child_pid, &wait_status) != 0) {
        (void)perror("native smoke supervisor: waitpid");
        return 2;
      }
      return exit_status;
    }
    if (state == CHILD_UNKNOWN) {
      (void)write_status(status_path, "unknown", error_number,
                         last_sequence);
      (void)fprintf(stderr, "native smoke supervisor: waitid failed: %s\n",
                    strerror(error_number));
    }

    struct pollfd control_fd = {STDIN_FILENO, POLLIN, 0};
    int poll_status = poll(&control_fd, 1, 100);
    if (poll_status < 0) {
      if (errno == EINTR) {
        continue;
      }
      int saved_errno = errno;
      (void)write_status(status_path, "unknown", saved_errno,
                         last_sequence);
      (void)fprintf(stderr,
                    "native smoke supervisor: control poll failed: %s\n",
                    strerror(saved_errno));
      continue;
    }
    if (poll_status == 0) {
      continue;
    }
    if ((control_fd.revents & (POLLERR | POLLHUP | POLLNVAL)) != 0) {
      (void)write_status(status_path, "unknown", EPIPE, last_sequence);
      (void)fprintf(stderr,
                    "native smoke supervisor: control channel closed\n");
      continue;
    }

    char read_buffer[128];
    ssize_t read_count = read(STDIN_FILENO, read_buffer, sizeof(read_buffer));
    if (read_count < (ssize_t)0) {
      if (errno == EINTR || errno == EAGAIN) {
        continue;
      }
      int saved_errno = errno;
      (void)write_status(status_path, "unknown", saved_errno,
                         last_sequence);
      continue;
    }
    for (ssize_t index = 0; index < read_count; ++index) {
      if (read_buffer[index] == '\n') {
        if (discarding_line) {
          discarding_line = false;
        } else {
          input_buffer[buffered] = '\0';
          int signal_number = 0;
          unsigned long command_sequence = 0UL;
          if (parse_command(input_buffer, &signal_number,
                            &command_sequence) != 0) {
            (void)fprintf(stderr,
                          "native smoke supervisor: malformed control command ignored\n");
          } else if (command_sequence <= last_sequence) {
            (void)fprintf(stderr,
                          "native smoke supervisor: stale control sequence ignored\n");
          } else {
            int signal_status = send_requested_signal(
                child_pid, signal_number, command_sequence, status_path);
            if (signal_status == 0 || signal_status == 1 ||
                signal_status == 2) {
              last_sequence = command_sequence;
            }
          }
        }
        buffered = 0;
      } else if (discarding_line) {
        continue;
      } else if (read_buffer[index] == '\0') {
        buffered = 0;
        discarding_line = true;
        (void)fprintf(stderr,
                      "native smoke supervisor: malformed control command ignored\n");
      } else if (buffered + 1 < sizeof(input_buffer)) {
        input_buffer[buffered] = read_buffer[index];
        buffered += 1;
      } else {
        buffered = 0;
        discarding_line = true;
        (void)fprintf(stderr,
                      "native smoke supervisor: oversized control command ignored\n");
      }
    }
  }
}

int main(int argc, char **argv) {
  struct sigaction child_action;
  memset(&child_action, 0, sizeof(child_action));
  child_action.sa_handler = SIG_DFL;
  if (sigemptyset(&child_action.sa_mask) != 0 ||
      sigaction(SIGCHLD, &child_action, NULL) != 0) {
    (void)perror("native smoke supervisor: configure SIGCHLD");
    return 2;
  }

  if (argc == 2 && strcmp(argv[1], "--test-exit-reuse-control") == 0) {
    return run_exit_reuse_control();
  }

  if (argc < 4 || strcmp(argv[2], "--") != 0) {
    (void)fprintf(stderr,
                  "usage: %s <status-path> -- <program> [arguments...]\n",
                  argv[0]);
    return 2;
  }

  return run_supervisor(argv[1], &argv[3]);
}
