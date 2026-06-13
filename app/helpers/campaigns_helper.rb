module CampaignsHelper
  STATUS_STYLES = {
    # recipient
    "queued"     => "bg-slate-100 text-slate-600 ring-slate-500/20",
    "sent"       => "bg-emerald-50 text-emerald-700 ring-emerald-600/20",
    "failed"     => "bg-rose-50 text-rose-700 ring-rose-600/20",
    # campaign
    "pending"    => "bg-amber-50 text-amber-700 ring-amber-600/20",
    "processing" => "bg-blue-50 text-blue-700 ring-blue-600/20",
    "completed"  => "bg-emerald-50 text-emerald-700 ring-emerald-600/20"
  }.freeze

  # Color-coded pill shared by campaign and recipient statuses.
  def status_badge(status)
    classes = STATUS_STYLES.fetch(status, "bg-slate-100 text-slate-600 ring-slate-500/20")
    pulse = "processing" == status ? " before:animate-pulse" : ""
    tag.span(
      status.titleize,
      class: "inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-xs " \
              "font-medium ring-1 ring-inset #{classes} " \
              "before:h-1.5 before:w-1.5 before:rounded-full before:bg-current#{pulse}"
    )
  end
end
