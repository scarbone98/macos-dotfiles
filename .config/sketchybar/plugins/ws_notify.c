#include <bootstrap.h>
#include <mach/mach.h>
#include <mach/message.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

struct mach_message {
  mach_msg_header_t header;
  mach_msg_size_t msgh_descriptor_count;
  mach_msg_ool_descriptor_t descriptor;
};

struct mach_buffer {
  struct mach_message message;
  mach_msg_trailer_t trailer;
};

static const char *WORKSPACES[] = {"1", "2", "3", "q", "w", "e", "a"};
static const size_t NUM_WORKSPACES = sizeof(WORKSPACES) / sizeof(WORKSPACES[0]);

static void append_tok(char *buf, size_t *pos, size_t cap, const char *s) {
  size_t n = strlen(s) + 1;
  if (*pos + n < cap) {
    memcpy(buf + *pos, s, n);
    *pos += n;
  }
}

static void write_file_str(const char *path, const char *content) {
  FILE *f = fopen(path, "w");
  if (f) {
    fputs(content, f);
    fclose(f);
  }
}

int main(void) {
  const char *focused = getenv("AEROSPACE_FOCUSED_WORKSPACE");
  if (!focused || !focused[0]) return 0;

  // Record timestamp & focused workspace FIRST so concurrent front_app_switched skips aerospace IPC
  char ts_buf[32];
  snprintf(ts_buf, sizeof(ts_buf), "%ld\n", (long)time(NULL));
  write_file_str("/tmp/sketchybar_ws_switched", ts_buf);

  char ws_buf[32];
  snprintf(ws_buf, sizeof(ws_buf), "%s\n", focused);
  write_file_str("/tmp/sketchybar_focused_ws", ws_buf);

  // Build single null-delimited Mach payload for SketchyBar
  // Updating all 7 pills in one Mach message prevents stuck highlights under rapid switching
  char payload[2048];
  size_t pos = 0;

  for (size_t i = 0; i < NUM_WORKSPACES; i++) {
    char item[16];
    snprintf(item, sizeof(item), "space.%s", WORKSPACES[i]);
    append_tok(payload, &pos, sizeof(payload), "--set");
    append_tok(payload, &pos, sizeof(payload), item);
    if (strcmp(WORKSPACES[i], focused) == 0) {
      append_tok(payload, &pos, sizeof(payload), "background.color=0x88FF0000");
      append_tok(payload, &pos, sizeof(payload), "background.border_color=0xFFFF0000");
      append_tok(payload, &pos, sizeof(payload), "background.border_width=2");
      append_tok(payload, &pos, sizeof(payload), "label.shadow.drawing=on");
      append_tok(payload, &pos, sizeof(payload), "icon.shadow.drawing=on");
    } else {
      append_tok(payload, &pos, sizeof(payload), "background.color=0x44FFFFFF");
      append_tok(payload, &pos, sizeof(payload), "background.border_color=0xAAFFFFFF");
      append_tok(payload, &pos, sizeof(payload), "background.border_width=0");
      append_tok(payload, &pos, sizeof(payload), "label.shadow.drawing=off");
      append_tok(payload, &pos, sizeof(payload), "icon.shadow.drawing=off");
    }
  }
  payload[pos++] = '\0';

  mach_port_name_t task = mach_task_self();
  mach_port_t bs_port = MACH_PORT_NULL;
  mach_port_t port = MACH_PORT_NULL;
  if (task_get_special_port(task, TASK_BOOTSTRAP_PORT, &bs_port) != KERN_SUCCESS) return 0;
  if (bootstrap_look_up(bs_port, "git.felix.sketchybar", &port) != KERN_SUCCESS) return 0;

  mach_port_t response_port = MACH_PORT_NULL;
  if (mach_port_allocate(task, MACH_PORT_RIGHT_RECEIVE, &response_port) != KERN_SUCCESS) return 0;
  if (mach_port_insert_right(task, response_port, response_port, MACH_MSG_TYPE_MAKE_SEND) != KERN_SUCCESS) return 0;

  struct mach_message msg;
  memset(&msg, 0, sizeof(msg));
  msg.header.msgh_remote_port = port;
  msg.header.msgh_local_port = response_port;
  msg.header.msgh_id = response_port;
  msg.header.msgh_bits = MACH_MSGH_BITS_SET(MACH_MSG_TYPE_COPY_SEND,
                                            MACH_MSG_TYPE_MAKE_SEND,
                                            0,
                                            MACH_MSGH_BITS_COMPLEX);
  msg.header.msgh_size = sizeof(struct mach_message);
  msg.msgh_descriptor_count = 1;
  msg.descriptor.address = payload;
  msg.descriptor.size = (mach_msg_size_t)pos;
  msg.descriptor.copy = MACH_MSG_VIRTUAL_COPY;
  msg.descriptor.deallocate = false;
  msg.descriptor.type = MACH_MSG_OOL_DESCRIPTOR;

  mach_msg(&msg.header, MACH_SEND_MSG, sizeof(struct mach_message), 0,
           MACH_PORT_NULL, MACH_MSG_TIMEOUT_NONE, MACH_PORT_NULL);

  struct mach_buffer reply;
  memset(&reply, 0, sizeof(reply));
  mach_msg(&reply.message.header, MACH_RCV_MSG | MACH_RCV_TIMEOUT, 0,
           sizeof(struct mach_buffer), response_port, 100, MACH_PORT_NULL);
  mach_msg_destroy(&reply.message.header);
  return 0;
}
