class ExecutionsController < SimpleController

  def index
    self.check_during([Date.today - 1.day, Date.today + 4.day])
    @items = self.search_executions(@items)
  end

  def op
    result = @item.workflow.op(params[:type])
    redirect_to(result[:target], notice: result[:msg])
  end

  # Turbo Frame fragments for the shared data modal (no layout).
  def result
    render layout: false
  end

  def log
    render layout: false
  end

  private

  def resource_params
    params.require(:item).permit(:scheduled_at)
  end

end
