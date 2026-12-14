module ApplicationHelper

  def bootstrap_will_paginate(items)
    return unless items.respond_to?(:total_pages)

    content_tag(:nav, "aria-label" => "Pagination") do
      will_paginate(items, renderer: WillPaginate::ActionView::BootstrapLinkRenderer)
    end
  end

  # Status pill; styling lives in scheduler.scss (.execution-status).
  def execution_status(e)
    content_tag(:span, e.status, class: "execution-status status-#{e.status}", title: e.status)
  end

  def bootstrap_flash
    messages = []
    flash.each do |type, message|
      # Skip empty messages, e.g. for devise messages set to nothing in a locale file.
      next if message.blank?

      # Map Rails/Devise flash types onto Bootstrap 5 alert classes.
      type = type.to_sym
      type = :success if type == :notice
      type = :danger if [:alert, :error].include?(type)
      next unless [:danger, :info, :success, :warning].include?(type)

      Array(message).each do |msg|
        close_button = tag.button(type: "button", class: "btn-close", "data-bs-dismiss" => "alert", "aria-label" => "Close")
        messages << content_tag(:div, (close_button + msg.to_s).html_safe, class: "alert alert-#{type} alert-dismissible fade show")
      end
    end
    messages.join("\n").html_safe
  end

  def form_errors(f)
    list = [f.error_notification]
    if f.object.errors[:base].present?
      list << f.error_notification(message: f.object.errors[:base].to_sentence)
    end
    list.join("<br/>").html_safe
  end

  def hash_as_table(data)
    return unless data.present?

    render "shared/hash_as_table", data: data
  end

  def inline_hash(hash)
    hash.map do |k, v|
      [content_tag(:mark, k), content_tag(:span, v)]
    end.flatten.join(" ").html_safe
  end

  # Bootstrap 5 breadcrumb trail.
  def render_breadcrumbs
    return if @breadcrumbs.blank?

    items = @breadcrumbs.map do |breadcrumb|
      content_tag(:li, link_to(breadcrumb[:name], breadcrumb[:url], breadcrumb[:options] || {}), class: "breadcrumb-item")
    end
    content_tag(:nav, content_tag(:ol, items.join.html_safe, class: "breadcrumb"), "aria-label" => "breadcrumb")
  end

  def render_enabled(enabled)
    if enabled
      content_tag(:span, "Enabled", class: "badge text-bg-success")
    else
      content_tag(:span, "Disabled", class: "badge text-bg-secondary")
    end
  end

  # Row actions dropdown used by every list. `links` is an array of hashes
  # ({label:, path:, data: {}}) or the symbol :divider.
  def ops_dropdown(links)
    menu_items = links.map do |link|
      if link == :divider
        content_tag(:li, content_tag(:hr, class: "dropdown-divider"))
      else
        html_options = { class: "dropdown-item" }
        html_options[:data] = link[:data] if link[:data]
        content_tag(:li, link_to(link[:label], link[:path], html_options))
      end
    end

    button = tag.button(
      tag.i(class: "bi bi-three-dots-vertical") + tag.span("Actions", class: "visually-hidden"),
      type: "button", class: "btn btn-sm btn-outline-secondary dropdown-toggle",
      "data-bs-toggle" => "dropdown", "aria-expanded" => "false",
    )
    content_tag(:div, button + content_tag(:ul, menu_items.join.html_safe, class: "dropdown-menu dropdown-menu-end"), class: "dropdown")
  end

  # Button revealing an API token via popover (contents are set at render time).
  def token_button(token, label = "Token")
    tag.button(label, type: "button", class: "btn btn-link btn-sm p-0",
      "data-bs-toggle" => "popover", "data-bs-placement" => "bottom", "data-bs-content" => token)
  end

  # Opens the shared data modal (see layouts/_data_modal) and loads the given
  # URL into its Turbo Frame.
  def data_modal_link(name, url)
    link_to(name, url, class: "btn btn-link btn-sm p-0",
      data: { turbo_frame: "data-modal-frame", bs: { toggle: :modal, target: "#dataModal" } })
  end

  def format_time(t, user = nil)
    return unless t

    user ||= current_user
    t.in_time_zone(user.timezone)
  end

end
